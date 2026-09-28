import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:taxivip_driver/core/theme/app_colors.dart';
import 'package:taxivip_driver/core/theme/app_spacing.dart';
import 'package:taxivip_driver/data/models/servicio.dart';
import 'package:taxivip_driver/presentation/widgets/route_map.dart';
import 'package:taxivip_driver/presentation/widgets/ui/app_button.dart';
import 'package:taxivip_driver/presentation/widgets/ui/app_snackbar.dart';
import 'package:taxivip_driver/presentation/widgets/ui/bottom_action_bar.dart';
import 'package:taxivip_driver/presentation/widgets/ui/info_tile.dart';
import 'package:taxivip_driver/presentation/widgets/ui/route_stops.dart';
import 'package:taxivip_driver/presentation/widgets/ui/section_card.dart';
import 'package:taxivip_driver/presentation/widgets/ui/state_views.dart';
import 'package:taxivip_driver/presentation/widgets/ui/status_badge.dart';
import 'package:taxivip_driver/providers/historial_providers.dart';
import 'package:taxivip_driver/providers/navigation_providers.dart';
import 'package:taxivip_driver/providers/servicios_providers.dart';
import 'package:taxivip_driver/services/backend_api.dart';
import 'package:taxivip_driver/services/navigation_launcher.dart';

/// Botón para pasar al siguiente estado (`siguiente_estado` del backend).
const _accionLabel = {
  'en_camino': 'Voy en camino',
  'llego': 'Llegué al recojo',
  'en_curso': 'Inicié el viaje',
  'finalizado': 'Finalicé el viaje',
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
  bool _busy = false;

  FutureProvider<ServicioDetalle> get _detalleProvider => widget.desdeHistorial
      ? historialDetalleProvider(widget.servicioId)
      : servicioDetalleProvider(widget.servicioId);

  /// Ejecuta una acción del backend, muestra su error (ya viene redactado
  /// para el conductor) y refresca el detalle y la lista de Servicios.
  Future<void> _run(Future<void> Function(BackendApi api) action) async {
    setState(() => _busy = true);
    try {
      await action(ref.read(backendApiProvider));
    } on BackendException catch (e) {
      if (mounted) {
        showAppSnackBar(context, e.mensaje, type: SnackType.error);
      }
    } finally {
      ref
        ..invalidate(_detalleProvider)
        ..invalidate(misServiciosProvider);
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _advance(String estado) async {
    if (estado == 'finalizado') {
      final ok = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          icon: const Icon(Icons.flag_outlined),
          title: const Text('¿Finalizar el viaje?'),
          content: const Text(
            'Márcalo solo cuando el pasajero haya llegado a su destino.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(false),
              child: const Text('Cancelar'),
            ),
            FilledButton(
              onPressed: () => Navigator.of(context).pop(true),
              style: FilledButton.styleFrom(minimumSize: const Size(0, 44)),
              child: const Text('Finalizar'),
            ),
          ],
        ),
      );
      if (ok != true) return;
    }
    await _run((api) => api.cambiarEstado(widget.servicioId, estado));
  }

  Future<void> _navigate(Parada? parada, NavigationApp app) async {
    final lat = parada?.lat;
    final lng = parada?.lng;
    if (lat == null || lng == null) return;
    await ref
        .read(navigationLauncherProvider)
        .navigateTo(lat: lat, lng: lng, app: app);
  }

  @override
  Widget build(BuildContext context) {
    final detalleAsync = ref.watch(_detalleProvider);

    return Scaffold(
      appBar: AppBar(
        title: Text(
          detalleAsync.value?.terminado ?? false
              ? 'Detalle del servicio'
              : 'Servicio en curso',
        ),
      ),
      body: detalleAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, _) => ErrorState(
          title: 'No se pudo cargar el servicio',
          message: error is BackendException
              ? error.mensaje
              : 'Revisa tu conexión e intenta de nuevo.',
          onRetry: () => ref.invalidate(_detalleProvider),
        ),
        data: (detalle) => Column(
          children: [
            Expanded(
              child: RefreshIndicator(
                onRefresh: () => ref.refresh(
                  _detalleProvider.future,
                ),
                child: _content(detalle),
              ),
            ),
            ?_bottomAction(detalle),
          ],
        ),
      ),
    );
  }

  /// Acción principal fija abajo: el siguiente paso del viaje o, al
  /// terminar, volver a Servicios.
  Widget? _bottomAction(ServicioDetalle detalle) {
    final siguiente = detalle.siguienteEstado;
    if (siguiente != null && _accionLabel.containsKey(siguiente)) {
      return BottomActionBar(
        child: AppButton.primary(
          label: _accionLabel[siguiente]!,
          loading: _busy,
          onPressed: () => unawaited(_advance(siguiente)),
        ),
      );
    }
    if (detalle.estado == 'finalizado') {
      // Vuelve a donde se abrió (Servicios o Historial).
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

    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: AppSpacing.page,
      children: [
        _StatusHeader(detalle: detalle),
        const SizedBox(height: AppSpacing.md),
        ClipRRect(
          borderRadius: AppRadius.lgAll,
          child: SizedBox(
            height: 220,
            child: RouteMap(
              conductor: terminado
                  ? null
                  : RouteMap.point(posicion?.latitude, posicion?.longitude),
              origen: RouteMap.point(detalle.origen?.lat, detalle.origen?.lng),
              destino: RouteMap.point(
                detalle.destino?.lat,
                detalle.destino?.lng,
              ),
            ),
          ),
        ),
        if (!terminado) ...[
          const SizedBox(height: AppSpacing.sm),
          Row(
            children: [
              for (final app in NavigationApp.values) ...[
                if (app != NavigationApp.values.first)
                  const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () =>
                        unawaited(_navigate(paradaNavegacion, app)),
                    icon: const Icon(Icons.navigation_outlined, size: 18),
                    label: Text(app.label),
                    style: OutlinedButton.styleFrom(
                      minimumSize: const Size.fromHeight(44),
                    ),
                  ),
                ),
              ],
            ],
          ),
          const SizedBox(height: AppSpacing.xxs),
          Text(
            detalle.haciaDestino
                ? 'La navegación te lleva al destino.'
                : 'La navegación te lleva al punto de recojo.',
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.bodySmall,
          ),
        ],
        const SizedBox(height: AppSpacing.md),
        _TripSection(detalle: detalle),
        const SizedBox(height: AppSpacing.sm),
        _PaymentSection(detalle: detalle),
        if (terminado &&
            (detalle.tiempos.isNotEmpty ||
                detalle.motivoCancelacion != null)) ...[
          const SizedBox(height: AppSpacing.sm),
          _TimelineSection(detalle: detalle),
        ],
        if (detalle.estado == 'finalizado' && detalle.cobrar != null) ...[
          const SizedBox(height: AppSpacing.sm),
          _Cobro(
            detalle: detalle,
            busy: _busy,
            onCobrado: () => unawaited(
              _run((api) => api.marcarCobrado(widget.servicioId)),
            ),
          ),
        ],
        const SizedBox(height: AppSpacing.md),
      ],
    );
  }
}

/// Estado actual, pasajero y avance del viaje por pasos.
class _StatusHeader extends StatelessWidget {
  const _StatusHeader({required this.detalle});

  /// Pasos del viaje en orden (solo representación visual del estado).
  static const _pasos = [
    'asignado',
    'en_camino',
    'llego',
    'en_curso',
    'finalizado',
  ];

  final ServicioDetalle detalle;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final paso = _pasos.indexOf(detalle.estado);
    final color = ServiceStatus.of(detalle.estado).color(context);

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.md),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(child: StatusBadge(estado: detalle.estado)),
                if (paso >= 0)
                  Text(
                    'Paso ${paso + 1} de ${_pasos.length}',
                    style: textTheme.labelMedium,
                  ),
              ],
            ),
            if (paso >= 0) ...[
              const SizedBox(height: AppSpacing.sm),
              Row(
                children: [
                  for (var i = 0; i < _pasos.length; i++) ...[
                    if (i > 0) const SizedBox(width: AppSpacing.xxs),
                    Expanded(
                      child: AnimatedContainer(
                        duration: AppDurations.normal,
                        height: 4,
                        decoration: BoxDecoration(
                          color: i <= paso
                              ? color
                              : context.palette.surfaceMuted,
                          borderRadius: BorderRadius.circular(2),
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ],
            const SizedBox(height: AppSpacing.md),
            Text('Pasajero', style: textTheme.labelMedium),
            const SizedBox(height: 2),
            Text(
              detalle.pasajero == null || detalle.pasajero!.isEmpty
                  ? '—'
                  : detalle.pasajero!,
              style: textTheme.titleLarge,
            ),
          ],
        ),
      ),
    );
  }
}

/// Hora, recorrido, vuelo e indicaciones de la central.
class _TripSection extends StatelessWidget {
  const _TripSection({required this.detalle});

  static final _fecha = DateFormat('dd/MM/yyyy HH:mm');

  final ServicioDetalle detalle;

  @override
  Widget build(BuildContext context) {
    final fecha = detalle.fechaHoraRecojo;
    final tipo = detalle.tipoServicio;
    final palette = context.palette;

    return SectionCard(
      title: 'Recorrido',
      trailing: tipo == null || tipo.isEmpty
          ? null
          : ServiceTypeBadge(tipo: tipo),
      children: [
        InfoTile(
          icon: Icons.schedule_rounded,
          iconColor: palette.info,
          label: detalle.programado ? 'Recojo programado' : 'Hora de recojo',
          value: fecha == null ? null : _fecha.format(fecha),
        ),
        RouteStops(
          origenLabel: 'Recojo',
          destinoLabel: 'Destino',
          origen: detalle.origen?.direccion,
          destino: detalle.destino?.direccion,
        ),
        if (detalle.numeroVuelo case final vuelo? when vuelo.isNotEmpty)
          InfoTile(icon: Icons.flight_rounded, label: 'Vuelo', value: vuelo),
        if (detalle.observaciones case final obs? when obs.isNotEmpty)
          InfoTile(
            icon: Icons.info_outline_rounded,
            iconColor: palette.warning,
            label: 'Indicaciones de la central',
            value: obs,
          ),
      ],
    );
  }
}

/// Lo que recibe el conductor y cómo paga el pasajero.
class _PaymentSection extends StatelessWidget {
  const _PaymentSection({required this.detalle});

  final ServicioDetalle detalle;

  @override
  Widget build(BuildContext context) {
    final pago = detalle.pagoConductor;
    final medio = detalle.medioPago;

    return SectionCard(
      title: 'Pago',
      children: [
        InfoTile(
          icon: Icons.account_balance_wallet_outlined,
          iconColor: context.palette.success,
          label: 'Recibes',
          value: pago == null ? null : 'S/ ${pago.toStringAsFixed(2)}',
        ),
        InfoTile(
          icon: Icons.credit_card_outlined,
          label: 'Medio de pago',
          value: medio == null ? null : medioPagoLabel(medio),
        ),
      ],
    );
  }
}

/// Servicio terminado: a qué hora pasó cada paso y, si la central lo canceló,
/// por qué.
class _TimelineSection extends StatelessWidget {
  const _TimelineSection({required this.detalle});

  static final _hora = DateFormat('dd/MM HH:mm');

  static const Map<String, (IconData, String)> _pasos = {
    'asignado': (Icons.assignment_ind_outlined, 'Asignado'),
    'en_camino': (Icons.directions_car_outlined, 'En camino'),
    'llego': (Icons.place_outlined, 'Llegó al recojo'),
    'en_curso': (Icons.route_outlined, 'Inició el viaje'),
    'finalizado': (Icons.flag_outlined, 'Finalizó'),
    'cancelado': (Icons.cancel_outlined, 'Cancelado'),
  };

  final ServicioDetalle detalle;

  @override
  Widget build(BuildContext context) {
    final motivo = detalle.motivoCancelacion;

    return SectionCard(
      title: 'Tiempos',
      children: [
        for (final MapEntry(key: estado, value: (icono, label))
            in _pasos.entries)
          if (detalle.tiempos[estado] case final fecha?)
            InfoTile(icon: icono, label: label, value: _hora.format(fecha)),
        if (motivo != null && motivo.isNotEmpty)
          InfoTile(
            icon: Icons.info_outline_rounded,
            iconColor: Theme.of(context).colorScheme.error,
            label: 'Motivo de la cancelación',
            value: motivo,
          ),
      ],
    );
  }
}

/// Al finalizar un viaje en efectivo: cuánto cobrar y el botón "Cobré".
class _Cobro extends StatelessWidget {
  const _Cobro({
    required this.detalle,
    required this.busy,
    required this.onCobrado,
  });

  final ServicioDetalle detalle;
  final bool busy;
  final VoidCallback onCobrado;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final palette = context.palette;
    final color = detalle.cobrado ? palette.success : palette.warning;
    final monto = 'S/ ${detalle.cobrar!.toStringAsFixed(2)}';

    return Card(
      color: color.withValues(alpha: 0.08),
      shape: RoundedRectangleBorder(
        borderRadius: AppRadius.lgAll,
        side: BorderSide(color: color.withValues(alpha: 0.4)),
      ),
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.md),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Icon(
                  detalle.cobrado
                      ? Icons.check_circle_rounded
                      : Icons.payments_outlined,
                  color: color,
                  size: 20,
                ),
                const SizedBox(width: AppSpacing.xs),
                Text(
                  detalle.cobrado ? 'Cobrado' : 'Cobrar al pasajero',
                  style: textTheme.titleSmall,
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.xs),
            Text(monto, style: textTheme.headlineMedium),
            if (!detalle.cobrado) ...[
              const SizedBox(height: AppSpacing.md),
              AppButton.primary(
                label: 'Cobré',
                icon: Icons.check_rounded,
                loading: busy,
                onPressed: onCobrado,
              ),
            ],
          ],
        ),
      ),
    );
  }
}
