import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:geolocator/geolocator.dart';
import 'package:go_router/go_router.dart';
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

/// Lista de servicios disponibles; al tocar uno se abre su ventana. Arriba,
/// los servicios que el conductor ya tomó y siguen en curso.
class ServicesScreen extends ConsumerWidget {
  const ServicesScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final serviciosAsync = ref.watch(serviciosDisponiblesProvider);
    // Para la distancia al recojo; sin GPS o permiso, las tarjetas la omiten.
    final posicion = ref.watch(currentPositionProvider).value;
    final activos = ref.watch(misServiciosActivosProvider).value ?? const [];

    return DrawerPage(
      title: 'Servicios',
      body: RefreshIndicator(
        // La bolsa depende de la posición: al invalidarla se vuelve a pedir
        // con la ubicación nueva.
        onRefresh: () {
          ref
            ..invalidate(currentPositionProvider)
            ..invalidate(misServiciosActivosProvider);
          return ref.read(serviciosDisponiblesProvider.future);
        },
        child: CustomScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          slivers: [
            if (activos.isNotEmpty)
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.md,
                  AppSpacing.md,
                  AppSpacing.md,
                  0,
                ),
                sliver: SliverList.list(
                  children: [
                    const SectionHeader(title: 'En curso'),
                    for (final activo in activos) ...[
                      _ActiveServiceCard(activo: activo),
                      const SizedBox(height: AppSpacing.sm),
                    ],
                  ],
                ),
              ),
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.md,
                AppSpacing.md,
                AppSpacing.md,
                0,
              ),
              sliver: SliverToBoxAdapter(
                child: SectionHeader(
                  title: 'Disponibles',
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
                    onRetry: () => ref.invalidate(serviciosDisponiblesProvider),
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
                          title: 'Por ahora no hay servicios disponibles',
                          message:
                              'Cuando la central confirme un servicio '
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

/// Servicio tomado que sigue en curso; al tocarlo se abre.
class _ActiveServiceCard extends StatelessWidget {
  const _ActiveServiceCard({required this.activo});

  static final _hora = DateFormat('dd/MM HH:mm');

  final ServicioActivo activo;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final fecha = activo.fechaHoraRecojo;

    return Card(
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: AppRadius.lgAll,
        side: BorderSide(color: colorScheme.primary.withValues(alpha: 0.4)),
      ),
      color: colorScheme.primary.withValues(alpha: 0.06),
      child: InkWell(
        onTap: () => context.push('/servicio/${activo.id}'),
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.md),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    StatusBadge(estado: activo.estado),
                    const SizedBox(height: AppSpacing.xs),
                    Text(
                      activo.estado == 'asignado'
                          ? 'Tienes un servicio asignado'
                          : 'Tienes un servicio en curso',
                      style: textTheme.titleSmall,
                    ),
                    const SizedBox(height: 2),
                    Text(
                      [
                        if (fecha != null) _hora.format(fecha),
                        ?activo.origenDireccion,
                      ].join(' · '),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: textTheme.bodySmall,
                    ),
                  ],
                ),
              ),
              const SizedBox(width: AppSpacing.xs),
              Icon(Icons.chevron_right_rounded, color: colorScheme.primary),
            ],
          ),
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

  /// "3.4 km · 9 min" por calles (lo mismo que la ventana del servicio). Si
  /// el backend no pudo calcularlo, la distancia en línea recta como respaldo.
  String? _distanciaAlRecojo() {
    final tramo = servicio.haciaRecojo;
    if (tramo != null) {
      return '${tramo.distanciaKm.toStringAsFixed(1)} km · '
          '${tramo.duracionMin} min';
    }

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
    return '$distancia en línea recta';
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
    final tarifa = servicio.pagoConductor;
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
                        const SizedBox(height: AppSpacing.xs),
                        Wrap(
                          spacing: AppSpacing.xs,
                          runSpacing: AppSpacing.xxs,
                          children: [
                            if (tipo != null && tipo.isNotEmpty)
                              ServiceTypeBadge(tipo: tipo),
                            if (servicio.programado)
                              AppBadge(
                                label: 'Programado',
                                icon: Icons.event_outlined,
                                color: palette.info,
                              ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  if (tarifa != null)
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Text(
                          'S/ ${tarifa.toStringAsFixed(2)}',
                          style: textTheme.titleLarge?.copyWith(
                            color: colorScheme.primary,
                          ),
                        ),
                        Text('Recibes', style: textTheme.labelSmall),
                      ],
                    ),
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
                          : 'Pasajero a $distancia de ti',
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
