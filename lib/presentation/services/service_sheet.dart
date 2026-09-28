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
import 'package:taxivip_driver/presentation/widgets/ui/status_badge.dart';
import 'package:taxivip_driver/providers/servicios_providers.dart';
import 'package:taxivip_driver/services/backend_api.dart';

/// Abre la ventana del servicio seleccionado sobre la lista de Servicios.
Future<void> showServiceSheet(BuildContext context, Servicio servicio) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (context) => ServiceSheet(servicio: servicio),
  );
}

/// Mapa, datos del viaje y el botón para tomar el servicio.
class ServiceSheet extends ConsumerStatefulWidget {
  const ServiceSheet({required this.servicio, super.key});

  final Servicio servicio;

  @override
  ConsumerState<ServiceSheet> createState() => _ServiceSheetState();
}

class _ServiceSheetState extends ConsumerState<ServiceSheet> {
  bool _taking = false;

  Future<void> _take() async {
    setState(() => _taking = true);
    final messenger = ScaffoldMessenger.of(context);
    final theme = Theme.of(context);
    final navigator = Navigator.of(context);
    final router = GoRouter.of(context);
    final id = widget.servicio.id;

    String? error;
    try {
      await ref.read(backendApiProvider).tomarServicio(id);
    } on BackendException catch (e) {
      error = e.mensaje;
    }

    // Tomado, o ya no disponible: en ambos casos sale de la bolsa.
    ref
      ..invalidate(serviciosDisponiblesProvider)
      ..invalidate(misServiciosActivosProvider);
    if (!mounted) return;
    navigator.pop();
    if (error != null) {
      showAppSnackBarOn(messenger, theme, error, type: SnackType.error);
    } else {
      unawaited(router.push('/servicio/$id'));
    }
  }

  @override
  Widget build(BuildContext context) {
    final servicio = widget.servicio;
    final estimacion = ref.watch(estimacionServicioProvider(servicio.id));
    final posicion = estimacion.value?.posicion;
    final textTheme = Theme.of(context).textTheme;
    final tipo = servicio.tipoServicio;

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
                  children: [
                    Expanded(
                      child: Text(
                        'Servicio disponible',
                        style: textTheme.titleLarge,
                      ),
                    ),
                    if (tipo != null && tipo.isNotEmpty)
                      ServiceTypeBadge(tipo: tipo),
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
            label: 'Tomar servicio',
            icon: Icons.check_rounded,
            loading: _taking,
            onPressed: _take,
          ),
        ),
      ],
    );
  }
}

/// Hora y direcciones de recojo y destino, con tiempo y km de cada tramo.
class _TripInfo extends StatelessWidget {
  const _TripInfo({required this.servicio, required this.estimacion});

  static final _fecha = DateFormat('dd/MM/yyyy HH:mm');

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
    final fecha = servicio.fechaHoraRecojo;
    final sinPosicion =
        estimacion.hasValue && estimacion.value!.posicion == null;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        InfoTile(
          icon: Icons.schedule_rounded,
          iconColor: context.palette.info,
          label: servicio.programado ? 'Recojo programado' : 'Hora de recojo',
          value: fecha == null ? null : _fecha.format(fecha),
        ),
        const SizedBox(height: AppSpacing.lg),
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
