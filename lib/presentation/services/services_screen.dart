import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:geolocator/geolocator.dart';
import 'package:intl/intl.dart';
import 'package:taxivip_driver/core/theme/app_colors.dart';
import 'package:taxivip_driver/core/theme/app_spacing.dart';
import 'package:taxivip_driver/data/models/servicio.dart';
import 'package:taxivip_driver/presentation/services/service_sheet.dart';
import 'package:taxivip_driver/presentation/widgets/ui/drawer_page.dart';
import 'package:taxivip_driver/presentation/widgets/ui/route_stops.dart';
import 'package:taxivip_driver/presentation/widgets/ui/section_card.dart';
import 'package:taxivip_driver/presentation/widgets/ui/state_views.dart';
import 'package:taxivip_driver/presentation/widgets/ui/status_badge.dart';
import 'package:taxivip_driver/providers/navigation_providers.dart';
import 'package:taxivip_driver/providers/servicios_providers.dart';

/// Servicios asignados al conductor que no terminaron; al tocar uno se abre
/// su ventana (mapa, tiempos y el botón para ir al servicio).
class ServicesScreen extends ConsumerWidget {
  const ServicesScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final serviciosAsync = ref.watch(misServiciosProvider);
    // Para la distancia al recojo; sin GPS o permiso, las tarjetas la omiten.
    final posicion = ref.watch(currentPositionProvider).value;

    return DrawerPage(
      title: 'Servicios',
      body: RefreshIndicator(
        onRefresh: () {
          ref.invalidate(currentPositionProvider);
          return ref.refresh(misServiciosProvider.future);
        },
        child: CustomScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          slivers: [
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.md,
                AppSpacing.md,
                AppSpacing.md,
                0,
              ),
              sliver: SliverToBoxAdapter(
                child: SectionHeader(
                  title: 'Asignados',
                  trailing: serviciosAsync.value?.isNotEmpty ?? false
                      ? AppBadge(
                          label: '${serviciosAsync.value!.length}',
                          color: Theme.of(context).colorScheme.primary,
                        )
                      : null,
                ),
              ),
            ),
            ...serviciosAsync.when(
              loading: () => [
                const SliverPadding(
                  padding: EdgeInsets.symmetric(horizontal: AppSpacing.md),
                  sliver: SliverToBoxAdapter(child: SkeletonList()),
                ),
              ],
              error: (error, _) => [
                SliverFillRemaining(
                  hasScrollBody: false,
                  child: ErrorState(
                    scrollable: false,
                    title: 'No se pudieron cargar los servicios',
                    message:
                        'Revisa tu conexión y desliza hacia abajo para '
                        'reintentar.',
                    onRetry: () => ref.invalidate(misServiciosProvider),
                  ),
                ),
              ],
              data: (servicios) => servicios.isEmpty
                  ? [
                      const SliverFillRemaining(
                        hasScrollBody: false,
                        child: EmptyState(
                          scrollable: false,
                          icon: Icons.local_taxi_outlined,
                          title: 'No tienes servicios asignados',
                          message:
                              'Cuando la central te asigne un servicio '
                              'aparecerá aquí. Desliza hacia abajo para '
                              'actualizar.',
                        ),
                      ),
                    ]
                  : [
                      SliverPadding(
                        padding: const EdgeInsets.fromLTRB(
                          AppSpacing.md,
                          0,
                          AppSpacing.md,
                          AppSpacing.xl,
                        ),
                        sliver: SliverList.separated(
                          itemCount: servicios.length,
                          separatorBuilder: (_, _) =>
                              const SizedBox(height: AppSpacing.sm),
                          itemBuilder: (context, index) => _ServiceCard(
                            servicio: servicios[index],
                            posicion: posicion,
                            onTap: () =>
                                showServiceSheet(context, servicios[index]),
                          ),
                        ),
                      ),
                    ],
            ),
          ],
        ),
      ),
    );
  }
}

class _ServiceCard extends StatelessWidget {
  const _ServiceCard({
    required this.servicio,
    required this.posicion,
    required this.onTap,
  });

  static final _hora = DateFormat('HH:mm');
  static final _fecha = DateFormat('dd/MM/yyyy');

  final Servicio servicio;

  /// Posición actual del conductor (null sin GPS o permiso).
  final Position? posicion;
  final VoidCallback onTap;

  /// Distancia en línea recta hasta el recojo. El tiempo y los km por calles
  /// están en la ventana del servicio.
  String? _distanciaAlRecojo() {
    final lat = servicio.origen?.lat;
    final lng = servicio.origen?.lng;
    final p = posicion;
    if (p == null || lat == null || lng == null) return null;
    final metros = Geolocator.distanceBetween(
      p.latitude,
      p.longitude,
      lat,
      lng,
    );
    final distancia = metros < 1000
        ? '${metros.round()} m'
        : '${(metros / 1000).toStringAsFixed(1)} km';
    return distancia;
  }

  /// "Hoy" / "Mañana" o la fecha.
  static String _dia(DateTime fecha) {
    final hoy = DateUtils.dateOnly(DateTime.now());
    final dia = DateUtils.dateOnly(fecha);
    final diff = dia.difference(hoy).inDays;
    if (diff == 0) return 'Hoy';
    if (diff == 1) return 'Mañana';
    return _fecha.format(fecha);
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final colorScheme = Theme.of(context).colorScheme;
    final palette = context.palette;
    final fecha = servicio.fechaHoraRecojo;
    final estado = servicio.estado;
    final tipo = servicio.tipoServicio;
    final distancia = _distanciaAlRecojo();

    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.md),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Text(
                              fecha == null ? '—' : _hora.format(fecha),
                              style: textTheme.titleLarge,
                            ),
                            if (fecha != null) ...[
                              const SizedBox(width: AppSpacing.xs),
                              Text(_dia(fecha), style: textTheme.bodySmall),
                            ],
                          ],
                        ),
                        if (tipo != null && tipo.isNotEmpty) ...[
                          const SizedBox(height: AppSpacing.xs),
                          ServiceTypeBadge(tipo: tipo),
                        ],
                      ],
                    ),
                  ),
                  if (estado != null) StatusBadge(estado: estado),
                ],
              ),
              const SizedBox(height: AppSpacing.md),
              RouteStops(
                origen: servicio.origen?.direccion,
                destino: servicio.destino?.direccion,
                compact: true,
              ),
              const SizedBox(height: AppSpacing.md),
              const Divider(),
              const SizedBox(height: AppSpacing.sm),
              Row(
                children: [
                  Icon(
                    Icons.near_me_outlined,
                    size: 18,
                    color: distancia == null
                        ? palette.textMuted
                        : colorScheme.secondary,
                  ),
                  const SizedBox(width: AppSpacing.xs),
                  Expanded(
                    child: Text(
                      distancia == null
                          ? 'Distancia no disponible'
                          : 'Recojo a $distancia en línea recta',
                      style: distancia == null
                          ? textTheme.bodySmall
                          : textTheme.labelLarge,
                    ),
                  ),
                  Text(
                    'Ver detalle',
                    style: textTheme.labelMedium?.copyWith(
                      color: colorScheme.primary,
                    ),
                  ),
                  Icon(
                    Icons.chevron_right_rounded,
                    size: 20,
                    color: colorScheme.primary,
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
