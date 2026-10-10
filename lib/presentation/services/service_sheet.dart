import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:taxivip_driver/core/theme/app_spacing.dart';
import 'package:taxivip_driver/data/models/servicio.dart';
import 'package:taxivip_driver/presentation/widgets/route_map.dart';
import 'package:taxivip_driver/presentation/widgets/ui/app_button.dart';
import 'package:taxivip_driver/presentation/widgets/ui/bottom_action_bar.dart';
import 'package:taxivip_driver/presentation/widgets/ui/plate.dart';
import 'package:taxivip_driver/presentation/widgets/ui/route_stops.dart';
import 'package:taxivip_driver/presentation/widgets/ui/status_badge.dart';
import 'package:taxivip_driver/providers/servicios_providers.dart';

/// Abre la ventana del servicio seleccionado sobre la lista de Servicios.
Future<void> showServiceSheet(BuildContext context, Servicio servicio) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (context) => ServiceSheet(servicio: servicio),
  );
}

/// Mapa, datos del viaje y el botón para ir a la pantalla del servicio.
class ServiceSheet extends ConsumerWidget {
  const ServiceSheet({required this.servicio, super.key});

  static final _hora = DateFormat('HH:mm');
  static final _fecha = DateFormat('dd/MM');

  /// "hoy" / "mañana" o la fecha.
  static String _dia(DateTime fecha) {
    final hoy = DateUtils.dateOnly(DateTime.now());
    final diff = DateUtils.dateOnly(fecha).difference(hoy).inDays;
    if (diff == 0) return 'hoy';
    if (diff == 1) return 'mañana';
    return _fecha.format(fecha);
  }

  final Servicio servicio;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final estimacion = ref.watch(estimacionServicioProvider(servicio.id));
    final posicion = estimacion.value?.posicion;
    final textTheme = Theme.of(context).textTheme;
    final tipo = servicio.tipoServicio;
    final estado = servicio.estado;
    final fecha = servicio.fechaHoraRecojo;

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Flexible(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.md,
              0,
              AppSpacing.md,
              AppSpacing.md,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Plate(
                      caption: fecha == null
                          ? 'Recojo'
                          : 'Recojo ${_dia(fecha)}',
                      figure: fecha == null ? '—' : _hora.format(fecha),
                    ),
                    const SizedBox(width: AppSpacing.md),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Semantics(
                            header: true,
                            child: Text(
                              'Servicio asignado',
                              style: textTheme.titleLarge,
                            ),
                          ),
                          const SizedBox(height: AppSpacing.xxs),
                          if (estado != null) StatusBadge(estado: estado),
                          if (tipo != null && tipo.isNotEmpty) ...[
                            const SizedBox(height: AppSpacing.xs),
                            ServiceTypeBadge(tipo: tipo),
                          ],
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.md),
                ClipRRect(
                  borderRadius: AppRadius.lgAll,
                  child: SizedBox(
                    height: 240,
                    child: RouteMap(
                      conductor: RouteMap.point(
                        posicion?.latitude,
                        posicion?.longitude,
                      ),
                      origen: RouteMap.point(
                        servicio.origen?.lat,
                        servicio.origen?.lng,
                      ),
                      destino: RouteMap.point(
                        servicio.destino?.lat,
                        servicio.destino?.lng,
                      ),
                      haciaDestino: estado == 'en_curso',
                    ),
                  ),
                ),
                const SizedBox(height: AppSpacing.lg),
                _TripInfo(servicio: servicio, estimacion: estimacion),
              ],
            ),
          ),
        ),
        BottomActionBar(
          child: AppButton.primary(
            label: 'Ver servicio',
            icon: Icons.arrow_forward_rounded,
            onPressed: () {
              final router = GoRouter.of(context);
              Navigator.of(context).pop();
              unawaited(router.push('/servicio/${servicio.id}'));
            },
          ),
        ),
      ],
    );
  }
}

/// Hora y direcciones de recojo y destino, con tiempo y km de cada tramo.
class _TripInfo extends StatelessWidget {
  const _TripInfo({required this.servicio, required this.estimacion});

  final Servicio servicio;
  final AsyncValue<EstimacionServicio> estimacion;

  /// "9 min · 3.4 km desde tu ubicación", o un texto de estado.
  String _detalle(Tramo? Function(Estimacion) tramo, String sufijo) {
    if (estimacion.isLoading) return 'Calculando…';
    final t = estimacion.value == null
        ? null
        : tramo(estimacion.value!.estimacion);
    if (t == null) return 'Sin estimación disponible';
    return '${t.duracionMin} min · ${t.distanciaKm.toStringAsFixed(1)} km '
        '$sufijo';
  }

  @override
  Widget build(BuildContext context) {
    final sinPosicion =
        estimacion.hasValue && estimacion.value!.posicion == null;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        RouteStops(
          origenLabel: 'Recojo',
          destinoLabel: 'Destino',
          origen: servicio.origen?.direccion,
          destino: servicio.destino?.direccion,
          origenDetail: sinPosicion
              ? 'Activa tu ubicación para ver cuánto tardas en llegar'
              : _detalle((e) => e.haciaRecojo, 'desde tu ubicación'),
          destinoDetail: _detalle((e) => e.viaje, 'de viaje'),
        ),
      ],
    );
  }
}
