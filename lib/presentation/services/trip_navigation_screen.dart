import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_navigation_flutter/google_navigation_flutter.dart';
import 'package:intl/intl.dart';
import 'package:taxivip_driver/core/theme/app_colors.dart';
import 'package:taxivip_driver/core/theme/app_spacing.dart';
import 'package:taxivip_driver/core/theme/app_text_styles.dart';
import 'package:taxivip_driver/data/models/servicio.dart';
import 'package:taxivip_driver/presentation/services/active_service_screen.dart';
import 'package:taxivip_driver/presentation/widgets/panic_button.dart';
import 'package:taxivip_driver/presentation/widgets/ui/app_button.dart';
import 'package:taxivip_driver/presentation/widgets/ui/plate.dart';
import 'package:taxivip_driver/presentation/widgets/ui/state_views.dart';
import 'package:taxivip_driver/providers/navigation_providers.dart';
import 'package:taxivip_driver/providers/servicios_providers.dart';
import 'package:taxivip_driver/services/backend_api.dart';

/// Navegación paso a paso dentro de la app (Navigation SDK de Google) hacia
/// el recojo (en camino) o el destino (en viaje), con voz y recálculo.
///
/// No escribe en el backend: al tocar la acción del panel ("Llegué al
/// recojo" / "Finalicé el viaje") se cierra con `true` y la pantalla del
/// servicio registra el paso con sus confirmaciones de siempre.
class TripNavigationScreen extends ConsumerStatefulWidget {
  const TripNavigationScreen({required this.servicioId, super.key});

  final String servicioId;

  @override
  ConsumerState<TripNavigationScreen> createState() =>
      _TripNavigationScreenState();
}

enum _Fase { preparando, navegando, error }

class _TripNavigationScreenState extends ConsumerState<TripNavigationScreen> {
  /// Reintentos de la ruta mientras el SDK todavía no tiene la ubicación.
  static const _reintentosUbicacion = 5;

  static final _hora = DateFormat('HH:mm');

  _Fase _fase = _Fase.preparando;
  String? _error;
  bool _sesionIniciada = false;
  bool _llego = false;
  RemainingTimeOrDistanceChangedEvent? _restante;
  final _suscripciones = <StreamSubscription<Object?>>[];

  /// Parada hacia la que se navega, fija mientras la pantalla está abierta.
  Parada? _parada;
  bool _haciaDestino = false;

  @override
  void initState() {
    super.initState();
    final detalle = ref.read(servicioDetalleProvider(widget.servicioId)).value;
    _haciaDestino = detalle?.haciaDestino ?? false;
    _parada = _haciaDestino ? detalle?.destino : detalle?.origen;
    unawaited(_preparar());
  }

  @override
  void dispose() {
    for (final s in _suscripciones) {
      unawaited(s.cancel());
    }
    if (_sesionIniciada) unawaited(_cerrarSesion());
    super.dispose();
  }

  Future<void> _cerrarSesion() async {
    try {
      await GoogleMapsNavigator.stopGuidance();
      await GoogleMapsNavigator.clearDestinations();
      await GoogleMapsNavigator.cleanup();
    } on Object catch (_) {
      // La sesión ya estaba cerrada.
    }
  }

  void _fallar(String mensaje) {
    if (mounted) {
      setState(() {
        _fase = _Fase.error;
        _error = mensaje;
      });
    }
  }

  /// Permiso de ubicación, términos de Google (solo la primera vez) y
  /// sesión de navegación. La ruta se pide al crearse el mapa.
  Future<void> _preparar() async {
    for (final s in _suscripciones) {
      unawaited(s.cancel());
    }
    _suscripciones.clear();
    // En `initState` ya está en `preparando` (y ahí no se puede setState).
    if (_fase != _Fase.preparando) {
      setState(() {
        _fase = _Fase.preparando;
        _error = null;
      });
    }
    if (_parada?.lat == null || _parada?.lng == null) {
      return _fallar(
        _haciaDestino
            ? 'El destino no tiene ubicación en el mapa: guíate por la '
                  'dirección.'
            : 'El recojo no tiene ubicación en el mapa: guíate por la '
                  'dirección.',
      );
    }
    try {
      await getDriverPosition();
    } on LocationUnavailable catch (e) {
      return _fallar(switch (e.issue) {
        LocationIssue.serviceDisabled =>
          'Activa la ubicación del celular para navegar.',
        LocationIssue.permissionDenied ||
        LocationIssue.permissionDeniedForever =>
          'Permite el acceso a tu ubicación para navegar.',
      });
    } on Object catch (_) {
      return _fallar('No se pudo obtener tu ubicación.');
    }

    try {
      if (!await GoogleMapsNavigator.areTermsAccepted()) {
        final aceptados =
            await GoogleMapsNavigator.showTermsAndConditionsDialog(
              'Navegación',
              'Taxi Vip',
            );
        if (!aceptados) {
          return _fallar(
            'Para navegar dentro de la app hay que aceptar las condiciones '
            'de Google.',
          );
        }
      }
      await GoogleMapsNavigator.initializeNavigationSession(
        // Si se cierra la app desde recientes, la navegación no sigue sola.
        taskRemovedBehavior: TaskRemovedBehavior.quitService,
      );
      _sesionIniciada = true;
    } on Object catch (_) {
      return _fallar('No se pudo iniciar la navegación.');
    }
    if (!mounted) return;

    _suscripciones.addAll([
      GoogleMapsNavigator.setOnArrivalListener((_) {
        if (mounted) setState(() => _llego = true);
      }),
      GoogleMapsNavigator.setOnRemainingTimeOrDistanceChangedListener(
        (event) {
          if (mounted) setState(() => _restante = event);
        },
        remainingTimeThresholdSeconds: 30,
        remainingDistanceThresholdMeters: 50,
      ),
    ]);
    setState(() => _fase = _Fase.navegando);
  }

  Future<void> _onViewCreated(GoogleNavigationViewController controller) async {
    try {
      await controller.setMyLocationEnabled(true);
      // El panel de abajo ya dice cuánto falta.
      await controller.setNavigationFooterEnabled(false);
      await _iniciarRuta();
      await controller.followMyLocation(CameraPerspective.tilted);
    } on PlatformException catch (_) {
      // La vista se cerró antes de que respondiera.
    }
  }

  Future<void> _iniciarRuta() async {
    final parada = _parada!;
    final destinos = Destinations(
      waypoints: [
        NavigationWaypoint.withLatLngTarget(
          title: _haciaDestino ? 'Destino' : 'Recojo',
          target: LatLng(latitude: parada.lat!, longitude: parada.lng!),
        ),
      ],
      displayOptions: NavigationDisplayOptions(showDestinationMarkers: true),
      routingOptions: RoutingOptions(travelMode: NavigationTravelMode.driving),
    );

    var estado = NavigationRouteStatus.locationUnavailable;
    // Recién abierta la sesión, el SDK puede no tener la ubicación todavía.
    for (var i = 0; i < _reintentosUbicacion; i++) {
      estado = await GoogleMapsNavigator.setDestinations(destinos);
      if (estado != NavigationRouteStatus.locationUnavailable || !mounted) {
        break;
      }
      await Future<void>.delayed(const Duration(seconds: 1));
    }
    if (!mounted) return;

    if (estado != NavigationRouteStatus.statusOk) {
      return _fallar(switch (estado) {
        NavigationRouteStatus.networkError =>
          'Sin conexión para calcular la ruta. Revisa tus datos móviles.',
        NavigationRouteStatus.locationUnavailable =>
          'Todavía no se tiene tu ubicación. Sal a un lugar despejado y '
              'reintenta.',
        NavigationRouteStatus.routeNotFound =>
          'No se encontró una ruta en auto hasta el punto.',
        NavigationRouteStatus.apiKeyNotAuthorized ||
        NavigationRouteStatus.quotaExceeded =>
          'La navegación no está disponible ahora. Avisa a la central.',
        _ => 'No se pudo calcular la ruta.',
      });
    }
    await GoogleMapsNavigator.setAudioGuidance(
      NavigationAudioGuidanceSettings(
        isBluetoothAudioEnabled: true,
        guidanceType: NavigationAudioGuidanceType.alertsAndGuidance,
      ),
    );
    await GoogleMapsNavigator.startGuidance();
  }

  @override
  Widget build(BuildContext context) {
    // Si la central cancela o reasigna el servicio, o el viaje cambia de
    // tramo, la navegación ya no sirve: vuelve a la pantalla del servicio.
    ref.listen(servicioDetalleProvider(widget.servicioId), (_, next) {
      final detalle = next.value;
      final quitado =
          next.error is BackendException &&
          (next.error! as BackendException).status == 404;
      final otroTramo =
          detalle != null &&
          (detalle.terminado ||
              !const {'en_camino', 'en_curso'}.contains(detalle.estado) ||
              detalle.haciaDestino != _haciaDestino);
      if ((quitado || otroTramo) && Navigator.of(context).canPop()) {
        Navigator.of(context).pop(false);
      }
    });
    final detalle = ref.watch(servicioDetalleProvider(widget.servicioId)).value;

    return Scaffold(
      body: switch (_fase) {
        _Fase.preparando => const Center(child: CircularProgressIndicator()),
        _Fase.error => SafeArea(
          child: Column(
            children: [
              Expanded(
                child: ErrorState(
                  title: 'No se pudo navegar',
                  message: _error ?? '',
                  onRetry: () {
                    if (_sesionIniciada) {
                      _sesionIniciada = false;
                      unawaited(_cerrarSesion().then((_) => _preparar()));
                    } else {
                      unawaited(_preparar());
                    }
                  },
                ),
              ),
              Padding(
                padding: const EdgeInsets.all(AppSpacing.md),
                child: AppButton.secondary(
                  label: 'Volver al servicio',
                  onPressed: () => Navigator.of(context).pop(false),
                ),
              ),
            ],
          ),
        ),
        _Fase.navegando => Column(
          children: [
            Expanded(
              child: GoogleMapsNavigationView(
                onViewCreated: (c) => unawaited(_onViewCreated(c)),
              ),
            ),
            _PanelNavegacion(
              haciaDestino: _haciaDestino,
              direccion: _parada?.direccion,
              restante: _restante,
              llego: _llego,
              accion: switch (detalle?.siguienteEstado) {
                final s? when s == 'llego' || s == 'finalizado' =>
                  accionServicioLabel[s],
                _ => null,
              },
              onAccion: () => Navigator.of(context).pop(true),
              onSalir: () => Navigator.of(context).pop(false),
              hora: _hora,
              servicioId: widget.servicioId,
            ),
          ],
        ),
      },
    );
  }
}

/// Panel fijo bajo el mapa: cuánto falta (la placa), a dónde se va y la
/// acción del momento para no tener que salir de la navegación.
class _PanelNavegacion extends StatelessWidget {
  const _PanelNavegacion({
    required this.haciaDestino,
    required this.direccion,
    required this.restante,
    required this.llego,
    required this.accion,
    required this.onAccion,
    required this.onSalir,
    required this.hora,
    required this.servicioId,
  });

  final bool haciaDestino;
  final String? direccion;
  final RemainingTimeOrDistanceChangedEvent? restante;
  final bool llego;
  final String? accion;
  final VoidCallback onAccion;
  final VoidCallback onSalir;
  final DateFormat hora;
  final String servicioId;

  static String _minutos(double segundos) {
    final min = (segundos / 60).ceil();
    if (min < 60) return '$min min';
    return '${min ~/ 60} h ${(min % 60).toString().padLeft(2, '0')}';
  }

  static DateTime _llegada(RemainingTimeOrDistanceChangedEvent restante) =>
      DateTime.now().add(Duration(seconds: restante.remainingTime.round()));

  static String _distancia(double metros) => metros >= 1000
      ? '${(metros / 1000).toStringAsFixed(1)} km'
      : '${metros.round()} m';

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final textTheme = theme.textTheme;
    final palette = context.palette;
    final restante = this.restante;
    final parada = haciaDestino ? 'destino' : 'recojo';

    return DecoratedBox(
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        border: Border(top: BorderSide(color: palette.border)),
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.md),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  if (llego)
                    Plate(caption: 'Llegaste al', figure: parada.toUpperCase())
                  else if (restante != null)
                    Plate(
                      caption: 'Llegas en',
                      figure: _minutos(restante.remainingTime),
                    ),
                  const SizedBox(width: AppSpacing.md),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          haciaDestino ? 'DESTINO' : 'RECOJO',
                          style: AppTextStyles.caps(
                            textTheme.labelSmall,
                          )?.copyWith(color: palette.textSecondary),
                        ),
                        const SizedBox(height: AppSpacing.xxs),
                        Text(
                          direccion ?? '',
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: textTheme.titleMedium,
                        ),
                        if (restante != null && !llego) ...[
                          const SizedBox(height: AppSpacing.xxs),
                          Text(
                            '${_distancia(restante.remainingDistance)} · '
                            'llegada ${hora.format(_llegada(restante))}',
                            style: textTheme.bodyMedium?.copyWith(
                              color: palette.textSecondary,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                  PanicButton(servicioId: servicioId),
                  IconButton(
                    onPressed: onSalir,
                    tooltip: 'Salir de la navegación',
                    icon: const Icon(Icons.close_rounded),
                    style: IconButton.styleFrom(
                      minimumSize: const Size.square(48),
                    ),
                  ),
                ],
              ),
              if (accion != null) ...[
                const SizedBox(height: AppSpacing.md),
                AppButton.primary(label: accion!, onPressed: onAccion),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
