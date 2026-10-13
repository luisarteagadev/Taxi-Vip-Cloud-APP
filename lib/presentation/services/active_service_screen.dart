import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:geolocator/geolocator.dart' show Geolocator;
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:taxivip_driver/core/theme/app_colors.dart';
import 'package:taxivip_driver/core/theme/app_spacing.dart';
import 'package:taxivip_driver/core/theme/app_text_styles.dart';
import 'package:taxivip_driver/data/models/servicio.dart';
import 'package:taxivip_driver/presentation/widgets/panic_button.dart';
import 'package:taxivip_driver/presentation/widgets/route_map.dart';
import 'package:taxivip_driver/presentation/widgets/ui/app_button.dart';
import 'package:taxivip_driver/presentation/widgets/ui/app_snackbar.dart';
import 'package:taxivip_driver/presentation/widgets/ui/bottom_action_bar.dart';
import 'package:taxivip_driver/presentation/widgets/ui/info_tile.dart';
import 'package:taxivip_driver/presentation/widgets/ui/plate.dart';
import 'package:taxivip_driver/presentation/widgets/ui/route_stops.dart';
import 'package:taxivip_driver/presentation/widgets/ui/section.dart';
import 'package:taxivip_driver/presentation/widgets/ui/state_views.dart';
import 'package:taxivip_driver/presentation/widgets/ui/status_badge.dart';
import 'package:taxivip_driver/providers/historial_providers.dart';
import 'package:taxivip_driver/providers/navigation_providers.dart';
import 'package:taxivip_driver/providers/servicios_providers.dart';
import 'package:taxivip_driver/services/backend_api.dart';

/// Botón para pasar al siguiente estado (`siguiente_estado` del backend).
const accionServicioLabel = {
  'en_camino': 'Voy en camino',
  'llego': 'Llegué al recojo',
  'en_curso': 'Inicié el viaje',
  'finalizado': 'Finalicé el viaje',
};

/// Confirmación tras registrar cada paso.
const _accionExito = {
  'en_camino': 'Registrado: vas en camino al recojo.',
  'llego': 'Registrado: llegaste al recojo.',
  'en_curso': 'Registrado: viaje iniciado.',
  'finalizado': 'Registrado: viaje finalizado.',
};

/// Servicio asignado al conductor: datos del viaje, navegación y los pasos
/// asignado → en camino → llegó → en viaje → finalizado. Si ya terminó
/// (se abre desde el Historial) es de solo lectura, con las horas de cada paso.
class ActiveServiceScreen extends ConsumerStatefulWidget {
  const ActiveServiceScreen({
    required this.servicioId,
    this.desdeHistorial = false,
    super.key,
  });

  final String servicioId;

  /// Abierto desde el Historial: el detalle se pide a
  /// `GET /conductor/historial/:id` (trae tiempos y motivo, y sirve para
  /// los cancelados).
  final bool desdeHistorial;

  @override
  ConsumerState<ActiveServiceScreen> createState() =>
      _ActiveServiceScreenState();
}

class _ActiveServiceScreenState extends ConsumerState<ActiveServiceScreen> {
  /// Cada cuánto se vuelve a pedir el detalle de un viaje en marcha, para
  /// enterarse si la central lo canceló o lo reasignó.
  static const _intervaloRefresco = Duration(seconds: 30);

  /// A más de esta distancia del recojo, "Llegué" pide confirmación.
  static const _distanciaLlegadaMetros = 300;

  /// Con el recojo a más de este tiempo, "Voy en camino" pide confirmación.
  static const _anticipacionEnCamino = Duration(hours: 2);

  static final _fechaRecojo = DateFormat('dd/MM HH:mm');

  bool _busy = false;
  Timer? _refresco;
  late final AppLifecycleListener _ciclo;

  FutureProvider<ServicioDetalle> get _detalleProvider => widget.desdeHistorial
      ? historialDetalleProvider(widget.servicioId)
      : servicioDetalleProvider(widget.servicioId);

  @override
  void initState() {
    super.initState();
    if (!widget.desdeHistorial) {
      _refresco = Timer.periodic(_intervaloRefresco, (_) => _refrescar());
    }
    // Al volver a la app: el viaje y la posición pudieron cambiar.
    _ciclo = AppLifecycleListener(
      onResume: () {
        _refrescar();
        ref.invalidate(currentPositionProvider);
      },
    );
  }

  @override
  void dispose() {
    _refresco?.cancel();
    _ciclo.dispose();
    super.dispose();
  }

  /// Vuelve a pedir el detalle sin tapar la pantalla (los datos anteriores
  /// siguen a la vista). No lo hace con una acción en curso ni si ya terminó.
  void _refrescar() {
    final detalle = ref.read(_detalleProvider).value;
    if (_busy || detalle == null || detalle.terminado) return;
    ref.invalidate(_detalleProvider);
  }

  /// Ejecuta una acción del backend y refresca el detalle y la lista de
  /// Servicios. Muestra [exito] si salió bien, o el error del backend (ya
  /// viene redactado para el conductor). Devuelve si el backend lo registró.
  Future<bool> _run(
    Future<void> Function(BackendApi api) action, {
    required String exito,
  }) async {
    final messenger = ScaffoldMessenger.of(context);
    final theme = Theme.of(context);
    var ok = false;
    setState(() => _busy = true);
    try {
      await action(ref.read(backendApiProvider));
      ok = true;
      showAppSnackBarOn(messenger, theme, exito, type: SnackType.success);
    } on BackendException catch (e) {
      showAppSnackBarOn(
        messenger,
        theme,
        // Sin respuesta no se sabe si el backend lo registró: el detalle
        // que se recarga abajo lo dice.
        e.status == null
            ? 'No se pudo confirmar por falta de conexión. Si el paso no '
                  'cambió, vuelve a intentarlo.'
            : e.mensaje,
        type: SnackType.error,
      );
    } finally {
      // Habilita el botón recién con el detalle nuevo: si no, por un instante
      // se vería el paso anterior y un segundo toque lo repetiría.
      ref
        ..invalidate(misServiciosProvider)
        ..invalidate(_detalleProvider);
      try {
        await ref.read(_detalleProvider.future);
      } on Object catch (_) {
        // El error de la recarga lo muestra la pantalla (aviso o estado).
      }
      if (mounted) setState(() => _busy = false);
    }
    return ok;
  }

  Future<bool> _confirmar({
    required IconData icon,
    required String title,
    required String message,
    required String confirmLabel,
    String cancelLabel = 'Cancelar',
  }) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        icon: Icon(icon),
        title: Text(title),
        content: Text(message),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: Text(cancelLabel),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            style: FilledButton.styleFrom(minimumSize: const Size(0, 48)),
            child: Text(confirmLabel),
          ),
        ],
      ),
    );
    return ok ?? false;
  }

  /// Metros del conductor a [parada] con una posición recién tomada; null si
  /// no se puede saber (sin GPS, sin permiso o sin coordenadas).
  Future<double?> _distanciaA(Parada? parada) async {
    final lat = parada?.lat;
    final lng = parada?.lng;
    if (lat == null || lng == null) return null;
    try {
      final pos = await getDriverPosition().timeout(
        const Duration(seconds: 5),
      );
      return Geolocator.distanceBetween(pos.latitude, pos.longitude, lat, lng);
    } on Object catch (_) {
      return null;
    }
  }

  /// Pide confirmación cuando el paso parece un toque por error: "Voy en
  /// camino" con el recojo lejano en el tiempo, o "Llegué" lejos del punto.
  Future<bool> _confirmarPaso(String estado, ServicioDetalle detalle) async {
    switch (estado) {
      case 'en_camino':
        final fecha = detalle.fechaHoraRecojo;
        if (fecha == null ||
            fecha.difference(DateTime.now()) <= _anticipacionEnCamino) {
          return true;
        }
        return _confirmar(
          icon: Icons.schedule_rounded,
          title: '¿Ya vas en camino?',
          message:
              'El recojo es el ${_fechaRecojo.format(fecha)}. La central y el '
              'pasajero verán que ya saliste.',
          confirmLabel: 'Sí, voy en camino',
          cancelLabel: 'Todavía no',
        );
      case 'llego':
        setState(() => _busy = true);
        final metros = await _distanciaA(detalle.origen);
        if (mounted) setState(() => _busy = false);
        if (!mounted || metros == null || metros <= _distanciaLlegadaMetros) {
          return mounted;
        }
        final distancia = metros >= 1000
            ? '${(metros / 1000).toStringAsFixed(1)} km'
            : '${metros.round()} m';
        return _confirmar(
          icon: Icons.place_outlined,
          title: '¿Ya llegaste al recojo?',
          message: 'Estás a $distancia del punto de recojo.',
          confirmLabel: 'Sí, llegué',
          cancelLabel: 'Todavía no',
        );
      case 'finalizado':
        return _confirmar(
          icon: Icons.flag_outlined,
          title: '¿Finalizar el viaje?',
          message: 'Márcalo solo cuando el pasajero haya llegado a su destino.',
          confirmLabel: 'Finalizar',
        );
    }
    return true;
  }

  Future<void> _advance(String estado, ServicioDetalle detalle) async {
    if (!await _confirmarPaso(estado, detalle) || !mounted) return;
    final ok = await _run(
      (api) => api.cambiarEstado(widget.servicioId, estado),
      exito: _accionExito[estado] ?? 'Listo.',
    );
    // Al salir al recojo o al iniciar el viaje se abre la navegación.
    if (ok && mounted && (estado == 'en_camino' || estado == 'en_curso')) {
      await _navegar();
    }
  }

  /// Abre la navegación dentro de la app hacia el recojo o el destino. Si
  /// el conductor toca ahí la acción del momento, se registra aquí.
  Future<void> _navegar() async {
    final avanzar = await context.push<bool>(
      '/servicio/${widget.servicioId}/navegar',
    );
    if (avanzar != true || !mounted) return;
    final detalle = ref.read(_detalleProvider).value;
    final siguiente = detalle?.siguienteEstado;
    if (detalle != null && siguiente != null) {
      await _advance(siguiente, detalle);
    }
  }

  @override
  Widget build(BuildContext context) {
    final detalleAsync = ref.watch(_detalleProvider);
    // Si la central lo quitó, la lista de Servicios también cambió.
    ref.listen(_detalleProvider, (_, next) {
      if (next.error case BackendException(status: 404)) {
        ref.invalidate(misServiciosProvider);
      }
    });
    final detalle = detalleAsync.value;
    final error = detalleAsync.error;

    return Scaffold(
      appBar: AppBar(
        title: Text(switch (detalle) {
          final d? when _porCobrar(d) => 'Cobro pendiente',
          final d? when d.terminado => 'Detalle del servicio',
          _ when widget.desdeHistorial => 'Detalle del servicio',
          _ => 'Servicio en curso',
        }),
        // Desde el Historial es un servicio pasado: no hay a quién alertar.
        actions: [
          if (!widget.desdeHistorial)
            PanicButton(servicioId: widget.servicioId),
          const SizedBox(width: AppSpacing.xs),
        ],
      ),
      body: switch ((detalle, error)) {
        // La central lo canceló o reasignó: los datos viejos ya no sirven.
        (_, BackendException(status: 404)) => _NoDisponible(
          desdeHistorial: widget.desdeHistorial,
        ),
        (final detalle?, _) => Column(
          children: [
            // Falló una recarga: se siguen mostrando los últimos datos.
            if (error != null)
              _AvisoSinConexion(
                reintentando: detalleAsync.isLoading,
                onRetry: () => ref.invalidate(_detalleProvider),
              ),
            Expanded(
              child: RefreshIndicator(
                onRefresh: () => ref.refresh(_detalleProvider.future),
                child: _content(detalle),
              ),
            ),
            ?_bottomAction(detalle),
          ],
        ),
        (null, final error?) => ErrorState(
          title: 'No se pudo cargar el servicio',
          message: error is BackendException
              ? error.mensaje
              : 'Revisa tu conexión e intenta de nuevo.',
          onRetry: () => ref.invalidate(_detalleProvider),
        ),
        (null, null) => const Center(child: CircularProgressIndicator()),
      },
    );
  }

  /// Viaje terminado con efectivo por cobrar: es lo único que importa ahora,
  /// así que el cobro pasa a la barra fija y el mapa se oculta.
  bool _porCobrar(ServicioDetalle detalle) =>
      !widget.desdeHistorial &&
      detalle.estado == 'finalizado' &&
      detalle.cobrar != null &&
      !detalle.cobrado;

  /// Acción principal fija abajo: el siguiente paso del viaje, el cobro o,
  /// al terminar, volver.
  Widget? _bottomAction(ServicioDetalle detalle) {
    final siguiente = detalle.siguienteEstado;
    if (siguiente != null && accionServicioLabel.containsKey(siguiente)) {
      return BottomActionBar(
        child: AppButton.primary(
          label: accionServicioLabel[siguiente]!,
          loading: _busy,
          onPressed: () => unawaited(_advance(siguiente, detalle)),
        ),
      );
    }
    if (_porCobrar(detalle)) {
      return BottomActionBar(
        child: _BarraCobro(
          monto: detalle.cobrar!,
          busy: _busy,
          onCobrado: () => unawaited(
            _run(
              (api) => api.marcarCobrado(widget.servicioId),
              exito: 'Cobro registrado.',
            ),
          ),
        ),
      );
    }
    if (detalle.estado == 'finalizado') {
      // Recién con el cobro registrado: vuelve a donde se abrió (Servicios o
      // Historial).
      return BottomActionBar(
        child: AppButton.secondary(
          label: 'Volver',
          onPressed: () =>
              context.canPop() ? context.pop() : context.go('/services'),
        ),
      );
    }
    return null;
  }

  Widget _content(ServicioDetalle detalle) {
    final posicion = ref.watch(currentPositionProvider).value;
    final terminado = detalle.terminado;
    // Antes de recoger al pasajero se navega al recojo; después, al destino.
    final paradaNavegacion = detalle.haciaDestino
        ? detalle.destino
        : detalle.origen;
    final puedeNavegar =
        paradaNavegacion?.lat != null && paradaNavegacion?.lng != null;
    final porCobrar = _porCobrar(detalle);

    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.md,
        AppSpacing.lg,
        AppSpacing.md,
        AppSpacing.md,
      ),
      children: [
        _StatusHeader(detalle: detalle, porCobrar: porCobrar),
        // Cobro ya registrado (en el Historial, cómo quedó), junto al estado.
        if (detalle.estado == 'finalizado' &&
            detalle.cobrar != null &&
            !porCobrar) ...[
          const SizedBox(height: AppSpacing.md),
          _Cobro(detalle: detalle),
        ],
        if (!porCobrar) ...[
          const SizedBox(height: AppSpacing.lg),
          ClipRRect(
            borderRadius: AppRadius.lgAll,
            child: SizedBox(
              height: 220,
              child: RouteMap(
                conductor: terminado
                    ? null
                    : RouteMap.point(posicion?.latitude, posicion?.longitude),
                origen: RouteMap.point(
                  detalle.origen?.lat,
                  detalle.origen?.lng,
                ),
                destino: RouteMap.point(
                  detalle.destino?.lat,
                  detalle.destino?.lng,
                ),
                haciaDestino: detalle.haciaDestino,
              ),
            ),
          ),
        ],
        // Se navega yendo al recojo o en viaje (al marcar el paso se abre
        // sola; este botón es para volver a ella).
        if (detalle.estado == 'en_camino' || detalle.estado == 'en_curso') ...[
          const SizedBox(height: AppSpacing.sm),
          AppButton.secondary(
            label: detalle.haciaDestino
                ? 'Navegar al destino'
                : 'Navegar al recojo',
            icon: Icons.navigation_outlined,
            onPressed: puedeNavegar && !_busy
                ? () => unawaited(_navegar())
                : null,
          ),
          // A dónde lleva la navegación ya lo dice la cabecera; aquí solo
          // se avisa si no se puede usar.
          if (!puedeNavegar) ...[
            const SizedBox(height: AppSpacing.xxs),
            Text(
              detalle.haciaDestino
                  ? 'El destino no tiene ubicación en el mapa: guíate por la '
                        'dirección.'
                  : 'El recojo no tiene ubicación en el mapa: guíate por la '
                        'dirección.',
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ],
        ],
        const SizedBox(height: AppSpacing.lg),
        _Pasos(detalle: detalle),
        _TripSection(detalle: detalle),
        // Mientras falta cobrar, la barra de abajo ya dice cuánto y cómo.
        if (!porCobrar) _PaymentSection(detalle: detalle),
      ],
    );
  }
}

/// Lo primero que se lee de reojo: la placa con la cifra del momento (hora
/// de recojo o monto a cobrar), qué hacer ahora, hacia qué dirección, el
/// pasajero y las indicaciones de la central.
class _StatusHeader extends StatelessWidget {
  const _StatusHeader({required this.detalle, required this.porCobrar});

  static final _hora = DateFormat('HH:mm');
  static final _fecha = DateFormat('dd/MM');

  final ServicioDetalle detalle;
  final bool porCobrar;

  /// "hoy", "mañana" o "12/10".
  static String _dia(DateTime fecha) {
    final hoy = DateUtils.dateOnly(DateTime.now());
    final dias = DateUtils.dateOnly(fecha).difference(hoy).inDays;
    return switch (dias) {
      0 => 'hoy',
      1 => 'mañana',
      _ => _fecha.format(fecha),
    };
  }

  /// Qué hacer ahora y hacia qué dirección.
  (String, String?) _momento() {
    final origen = detalle.origen?.direccion;
    return switch (detalle.estado) {
      'asignado' => ('Servicio asignado', origen),
      'en_camino' => ('Ve al recojo', origen),
      'llego' => ('Espera al pasajero', origen),
      'en_curso' => ('Rumbo al destino', detalle.destino?.direccion),
      'finalizado' when porCobrar => ('Cobra el viaje', null),
      'finalizado' => ('Viaje finalizado', null),
      'cancelado' => ('Servicio cancelado', null),
      _ => (ServiceStatus.of(detalle.estado).label, null),
    };
  }

  /// La cifra que manda ahora, como (rótulo, cifra); null si no hay ninguna.
  (String, String)? _placa() {
    final fecha = detalle.fechaHoraRecojo;
    final cobrar = detalle.cobrar;
    final monto = cobrar == null ? null : 'S/ ${cobrar.toStringAsFixed(2)}';
    String? hora(String paso) => detalle.tiempos[paso] == null
        ? null
        : _hora.format(detalle.tiempos[paso]!);

    switch (detalle.estado) {
      case 'asignado' || 'en_camino' || 'llego':
        if (fecha == null) return null;
        return ('Recojo ${_dia(fecha)}', _hora.format(fecha));
      case 'en_curso':
        if (monto != null) return ('Cobrar en efectivo', monto);
        if (hora('en_curso') case final h?) return ('Inició', h);
        return null;
      case 'finalizado':
        if (porCobrar) return ('Cobrar en efectivo', monto!);
        if (hora('finalizado') case final h?) return ('Finalizó', h);
        return null;
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final textTheme = theme.textTheme;
    final palette = context.palette;

    final (accion, direccion) = _momento();
    final placa = _placa();
    final pasajero = detalle.pasajero;
    final indicaciones = detalle.observaciones;
    final cancelado = detalle.estado == 'cancelado';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            if (placa != null) ...[
              // Corte seco al cambiar de cifra: se lee de reojo sin
              // animación que distraiga.
              Plate(caption: placa.$1, figure: placa.$2),
              const SizedBox(width: AppSpacing.md),
            ],
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Semantics(
                    header: true,
                    child: Text(
                      accion,
                      style: textTheme.headlineMedium?.copyWith(
                        color: cancelado ? theme.colorScheme.error : null,
                      ),
                    ),
                  ),
                  if (pasajero != null && pasajero.isNotEmpty) ...[
                    const SizedBox(height: AppSpacing.xxs),
                    Text(
                      pasajero,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: textTheme.bodyLarge?.copyWith(
                        color: palette.textSecondary,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
        if (direccion != null && direccion.isNotEmpty) ...[
          const SizedBox(height: AppSpacing.md),
          Text(
            direccion,
            maxLines: 3,
            overflow: TextOverflow.ellipsis,
            style: textTheme.headlineSmall,
          ),
        ],
        if (indicaciones != null && indicaciones.isNotEmpty) ...[
          const SizedBox(height: AppSpacing.md),
          DecoratedBox(
            decoration: BoxDecoration(
              color: palette.warning.withValues(alpha: 0.12),
              borderRadius: AppRadius.mdAll,
            ),
            child: Padding(
              padding: const EdgeInsets.all(AppSpacing.sm),
              child: MergeSemantics(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'INDICACIONES DE LA CENTRAL',
                      style: AppTextStyles.caps(
                        textTheme.labelSmall,
                      )?.copyWith(color: palette.warning),
                    ),
                    const SizedBox(height: AppSpacing.xxs),
                    Text(indicaciones, style: textTheme.bodyLarge),
                  ],
                ),
              ),
            ),
          ),
        ],
      ],
    );
  }
}

/// Los pasos del viaje como lista cronometrada: lo hecho con su hora pegada
/// al margen derecho, el paso actual como mini placa y lo que falta
/// atenuado. Un servicio cancelado muestra hasta dónde llegó y el motivo.
class _Pasos extends StatelessWidget {
  const _Pasos({required this.detalle});

  static final _hora = DateFormat('HH:mm');

  static const _pasos = [
    ('asignado', 'Asignado'),
    ('en_camino', 'En camino al recojo'),
    ('llego', 'Llegó al recojo'),
    ('en_curso', 'En viaje'),
    ('finalizado', 'Finalizado'),
  ];

  final ServicioDetalle detalle;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final palette = context.palette;
    final onSurface = Theme.of(context).colorScheme.onSurface;
    final cancelado = detalle.estado == 'cancelado';
    final actual = _pasos.indexWhere((p) => p.$1 == detalle.estado);
    final motivo = detalle.motivoCancelacion;

    // En un cancelado solo se listan los pasos que pasaron.
    final filas = cancelado
        ? _pasos.where((p) => detalle.tiempos.containsKey(p.$1)).toList()
        : _pasos;

    return Section(
      title: 'Pasos',
      spacing: 0,
      trailing: actual < 0
          ? null
          : Text(
              '${actual + 1} de ${_pasos.length}',
              style: textTheme.labelMedium,
            ),
      children: [
        for (final (i, (estado, label)) in filas.indexed)
          _Paso(
            label: label,
            hora: detalle.tiempos[estado] == null
                ? null
                : _hora.format(detalle.tiempos[estado]!),
            marca: switch (_pasos.indexWhere((p) => p.$1 == estado)) {
              _ when cancelado => _Marca.hecho,
              final j when j < actual => _Marca.hecho,
              final j when j == actual =>
                detalle.terminado ? _Marca.hecho : _Marca.actual,
              _ => _Marca.pendiente,
            },
            ultimo: i == filas.length - 1 && !cancelado,
            color: onSurface,
          ),
        if (cancelado) ...[
          _Paso(
            label: 'Cancelado por la central',
            hora: detalle.tiempos['cancelado'] == null
                ? null
                : _hora.format(detalle.tiempos['cancelado']!),
            marca: _Marca.cancelado,
            ultimo: true,
            color: Theme.of(context).colorScheme.error,
          ),
          if (motivo != null && motivo.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(
                left: AppSpacing.xl + AppSpacing.xxs,
                top: AppSpacing.xxs,
              ),
              child: Text(
                motivo,
                style: textTheme.bodyMedium?.copyWith(
                  color: palette.textSecondary,
                ),
              ),
            ),
        ],
      ],
    );
  }
}

enum _Marca { hecho, actual, pendiente, cancelado }

class _Paso extends StatelessWidget {
  const _Paso({
    required this.label,
    required this.hora,
    required this.marca,
    required this.ultimo,
    required this.color,
  });

  final String label;
  final String? hora;
  final _Marca marca;
  final bool ultimo;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final palette = context.palette;
    final pendiente = marca == _Marca.pendiente;

    final marcador = switch (marca) {
      _Marca.hecho => Icon(Icons.check_rounded, size: 18, color: color),
      _Marca.actual => const ColoredBox(
        color: AppColors.plate,
        child: SizedBox.square(dimension: 12),
      ),
      _Marca.pendiente => Container(
        width: 10,
        height: 10,
        decoration: BoxDecoration(
          border: Border.all(color: palette.textMuted, width: 1.5),
        ),
      ),
      _Marca.cancelado => Icon(Icons.close_rounded, size: 18, color: color),
    };

    return MergeSemantics(
      child: Semantics(
        label: switch (marca) {
          _Marca.hecho => 'Hecho',
          _Marca.actual => 'Paso actual',
          _Marca.pendiente => 'Pendiente',
          _Marca.cancelado => null,
        },
        child: IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              SizedBox(
                width: 20,
                child: Column(
                  children: [
                    SizedBox(height: 28, child: Center(child: marcador)),
                    if (!ultimo)
                      Expanded(
                        child: Container(
                          width: 1.5,
                          color: pendiente || marca == _Marca.actual
                              ? palette.border
                              : palette.textMuted,
                        ),
                      ),
                  ],
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.only(bottom: AppSpacing.xs),
                  child: SizedBox(
                    height: 28,
                    child: Align(
                      alignment: Alignment.centerLeft,
                      child: Text(
                        label,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: switch (marca) {
                          _Marca.actual => textTheme.titleMedium,
                          _Marca.pendiente => textTheme.bodyLarge?.copyWith(
                            color: palette.textMuted,
                          ),
                          _ => textTheme.bodyLarge?.copyWith(color: color),
                        },
                      ),
                    ),
                  ),
                ),
              ),
              SizedBox(
                height: 28,
                child: Align(
                  alignment: Alignment.centerRight,
                  child: Text(
                    hora ?? '',
                    style: AppTextStyles.plate(
                      19,
                      color: marca == _Marca.cancelado
                          ? color
                          : palette.textSecondary,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Hora, recorrido completo y vuelo (las indicaciones de la central van en
/// la cabecera).
class _TripSection extends StatelessWidget {
  const _TripSection({required this.detalle});

  static final _fecha = DateFormat('dd/MM/yyyy HH:mm');

  final ServicioDetalle detalle;

  @override
  Widget build(BuildContext context) {
    final fecha = detalle.fechaHoraRecojo;
    final tipo = detalle.tipoServicio;

    return Section(
      title: 'Recorrido',
      trailing: tipo == null || tipo.isEmpty
          ? null
          : ServiceTypeBadge(tipo: tipo),
      children: [
        RouteStops(
          origenLabel: 'Recojo',
          destinoLabel: 'Destino',
          origen: detalle.origen?.direccion,
          destino: detalle.destino?.direccion,
        ),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: InfoTile(
                label: detalle.programado
                    ? 'Recojo programado'
                    : 'Hora de recojo',
                value: fecha == null ? null : _fecha.format(fecha),
              ),
            ),
            if (detalle.numeroVuelo case final vuelo? when vuelo.isNotEmpty)
              Expanded(
                child: InfoTile(label: 'Vuelo', value: vuelo),
              ),
          ],
        ),
      ],
    );
  }
}

/// Cómo paga el pasajero y, cuando no está mirando, lo que recibe el
/// conductor.
class _PaymentSection extends StatelessWidget {
  const _PaymentSection({required this.detalle});

  final ServicioDetalle detalle;

  /// Lo que gana el conductor no se muestra con el pasajero cerca de la
  /// pantalla (en el recojo, en viaje y mientras falta cobrar): el servicio
  /// es premium y esa cifra no es para él.
  bool get _muestraGanancia => switch (detalle.estado) {
    'llego' || 'en_curso' => false,
    'finalizado' => detalle.cobrar == null || detalle.cobrado,
    _ => true,
  };

  @override
  Widget build(BuildContext context) {
    final pago = detalle.pagoConductor;
    final medio = detalle.medioPago;

    return Section(
      title: 'Pago',
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: InfoTile(
                label: 'Medio de pago',
                value: medio == null ? null : medioPagoLabel(medio),
              ),
            ),
            if (_muestraGanancia)
              Expanded(
                child: InfoTile(
                  label: 'Recibes',
                  value: pago == null ? null : 'S/ ${pago.toStringAsFixed(2)}',
                ),
              ),
          ],
        ),
      ],
    );
  }
}

/// Cobro en efectivo ya resuelto: "Cobrado" con el monto o, en el Historial,
/// que quedó sin registrar.
class _Cobro extends StatelessWidget {
  const _Cobro({required this.detalle});

  final ServicioDetalle detalle;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final palette = context.palette;
    final color = detalle.cobrado ? palette.success : palette.warning;

    return MergeSemantics(
      child: Row(
        children: [
          Icon(
            detalle.cobrado ? Icons.check_rounded : Icons.priority_high_rounded,
            color: color,
            size: 22,
          ),
          const SizedBox(width: AppSpacing.xs),
          Expanded(
            child: Text(
              detalle.cobrado
                  ? 'Cobrado en efectivo'
                  : 'Efectivo sin registrar',
              style: textTheme.titleMedium?.copyWith(color: color),
            ),
          ),
          Text(
            'S/ ${detalle.cobrar!.toStringAsFixed(2)}',
            style: AppTextStyles.plate(
              26,
              color: Theme.of(context).colorScheme.onSurface,
            ),
          ),
        ],
      ),
    );
  }
}

/// Barra fija al terminar un viaje en efectivo: el monto, grande para leerlo
/// de un vistazo (también el pasajero), y el botón para registrar el cobro.
class _BarraCobro extends StatelessWidget {
  const _BarraCobro({
    required this.monto,
    required this.busy,
    required this.onCobrado,
  });

  final double monto;
  final bool busy;
  final VoidCallback onCobrado;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.baseline,
          textBaseline: TextBaseline.alphabetic,
          children: [
            Expanded(
              child: Text('Efectivo', style: textTheme.titleMedium),
            ),
            Text(
              'S/ ${monto.toStringAsFixed(2)}',
              style: AppTextStyles.plate(
                32,
                color: Theme.of(context).colorScheme.onSurface,
              ),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.sm),
        AppButton.primary(
          label: 'Ya cobré',
          icon: Icons.check_rounded,
          loading: busy,
          onPressed: onCobrado,
        ),
      ],
    );
  }
}

/// Falló la última recarga: se siguen mostrando los datos anteriores.
class _AvisoSinConexion extends StatelessWidget {
  const _AvisoSinConexion({required this.reintentando, required this.onRetry});

  final bool reintentando;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Semantics(
      liveRegion: true,
      child: Material(
        color: context.palette.surfaceMuted,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.md,
            AppSpacing.xxs,
            AppSpacing.xs,
            AppSpacing.xxs,
          ),
          child: Row(
            children: [
              Icon(
                Icons.cloud_off_rounded,
                size: 20,
                color: theme.colorScheme.error,
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Text(
                  'Sin conexión. Estos son los últimos datos que se cargaron.',
                  style: theme.textTheme.bodyMedium,
                ),
              ),
              TextButton(
                onPressed: reintentando ? null : onRetry,
                child: Text(reintentando ? 'Reintentando…' : 'Reintentar'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// El backend ya no devuelve el servicio (404): la central lo canceló o se
/// lo asignó a otro conductor.
class _NoDisponible extends StatelessWidget {
  const _NoDisponible({required this.desdeHistorial});

  final bool desdeHistorial;

  @override
  Widget build(BuildContext context) {
    return EmptyState(
      icon: Icons.event_busy_rounded,
      title: desdeHistorial
          ? 'No encontramos este servicio'
          : 'Este servicio ya no está a tu cargo',
      message: desdeHistorial
          ? 'Ya no aparece en tu historial.'
          : 'La central lo canceló o se lo asignó a otro conductor. Si '
                'tienes dudas, comunícate con la central.',
      action: OutlinedButton(
        onPressed: () => desdeHistorial
            ? (context.canPop() ? context.pop() : context.go('/history'))
            : context.go('/services'),
        style: OutlinedButton.styleFrom(minimumSize: const Size(160, 48)),
        child: Text(desdeHistorial ? 'Volver' : 'Ir a Servicios'),
      ),
    );
  }
}
