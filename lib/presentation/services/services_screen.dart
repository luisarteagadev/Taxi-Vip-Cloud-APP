import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:geolocator/geolocator.dart';
import 'package:intl/intl.dart';
import 'package:taxivip_driver/core/theme/app_colors.dart';
import 'package:taxivip_driver/core/theme/app_spacing.dart';
import 'package:taxivip_driver/core/theme/app_text_styles.dart';
import 'package:taxivip_driver/data/models/servicio.dart';
import 'package:taxivip_driver/presentation/services/oferta_card.dart';
import 'package:taxivip_driver/presentation/services/service_sheet.dart';
import 'package:taxivip_driver/presentation/widgets/ui/drawer_page.dart';
import 'package:taxivip_driver/presentation/widgets/ui/plate.dart';
import 'package:taxivip_driver/presentation/widgets/ui/route_stops.dart';
import 'package:taxivip_driver/presentation/widgets/ui/section.dart';
import 'package:taxivip_driver/presentation/widgets/ui/state_views.dart';
import 'package:taxivip_driver/presentation/widgets/ui/status_badge.dart';
import 'package:taxivip_driver/presentation/widgets/ui/tap_card.dart';
import 'package:taxivip_driver/providers/navigation_providers.dart';
import 'package:taxivip_driver/providers/ofertas_providers.dart';
import 'package:taxivip_driver/providers/servicios_providers.dart';

/// Arriba, la oferta vigente (para aceptarla o rechazarla); debajo, los
/// servicios asignados al conductor que no terminaron. Al tocar uno se abre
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
          ref
            ..invalidate(currentPositionProvider)
            ..invalidate(misOfertasProvider);
          return ref.refresh(misServiciosProvider.future);
        },
        child: CustomScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          slivers: [
            const SliverPadding(
              padding: EdgeInsets.fromLTRB(
                AppSpacing.md,
                AppSpacing.md,
                AppSpacing.md,
                0,
              ),
              sliver: SliverToBoxAdapter(child: OfertasActivas()),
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
                  title: 'Asignados',
                  trailing: serviciosAsync.value?.isNotEmpty ?? false
                      ? Text(
                          '${serviciosAsync.value!.length}',
                          style: AppTextStyles.plate(
                            20,
                            color: Theme.of(context).colorScheme.onSurface,
                          ),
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
                          itemBuilder: (context, index) => _ServiceRow(
                            servicio: servicios[index],
                            posicion: posicion,
                            // La lista viene ordenada por hora: el primero
                            // es el que sigue.
                            proximo: index == 0,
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

/// Fila de un servicio. El próximo ([proximo]) se levanta: placa con la hora,
/// recorrido completo y distancia; los demás quedan en una línea atenuada.
class _ServiceRow extends StatelessWidget {
  const _ServiceRow({
    required this.servicio,
    required this.posicion,
    required this.proximo,
    required this.onTap,
  });

  static final _hora = DateFormat('HH:mm');
  static final _fecha = DateFormat('dd/MM');

  final Servicio servicio;

  /// Posición actual del conductor (null sin GPS o permiso).
  final Position? posicion;
  final bool proximo;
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
    return metros < 1000
        ? '${metros.round()} m'
        : '${(metros / 1000).toStringAsFixed(1)} km';
  }

  /// "Hoy" / "Mañana" o la fecha.
  static String _dia(DateTime fecha) {
    final hoy = DateUtils.dateOnly(DateTime.now());
    final diff = DateUtils.dateOnly(fecha).difference(hoy).inDays;
    if (diff == 0) return 'Hoy';
    if (diff == 1) return 'Mañana';
    return _fecha.format(fecha);
  }

  @override
  Widget build(BuildContext context) {
    return TapCard(
      onTap: onTap,
      child: proximo ? _destacado(context) : _compacto(context),
    );
  }

  Widget _destacado(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final palette = context.palette;
    final fecha = servicio.fechaHoraRecojo;
    final estado = servicio.estado;
    final tipo = servicio.tipoServicio;
    final distancia = _distanciaAlRecojo();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Plate(
              caption: fecha == null ? 'Recojo' : 'Recojo ${_dia(fecha)}',
              figure: fecha == null ? '—' : _hora.format(fecha),
            ),
            const SizedBox(width: AppSpacing.md),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (estado != null) StatusBadge(estado: estado),
                  if (tipo != null && tipo.isNotEmpty) ...[
                    const SizedBox(height: AppSpacing.xs),
                    ServiceTypeBadge(tipo: tipo),
                  ],
                  const SizedBox(height: AppSpacing.xs),
                  Text(
                    distancia == null
                        ? 'Distancia no disponible'
                        : 'A $distancia en línea recta',
                    style: distancia == null
                        ? textTheme.bodySmall?.copyWith(
                            color: palette.textMuted,
                          )
                        : textTheme.titleSmall,
                  ),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.md),
        RouteStops(
          origen: servicio.origen?.direccion,
          destino: servicio.destino?.direccion,
        ),
      ],
    );
  }

  Widget _compacto(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final palette = context.palette;
    final fecha = servicio.fechaHoraRecojo;
    final estado = servicio.estado;

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: 64,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                fecha == null ? '—' : _hora.format(fecha),
                style: AppTextStyles.plate(24, color: palette.textSecondary),
              ),
              if (fecha != null)
                Text(
                  _dia(fecha),
                  style: textTheme.bodySmall?.copyWith(
                    color: palette.textMuted,
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(width: AppSpacing.sm),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Atenuado: lo que manda es el próximo servicio.
              Opacity(
                opacity: 0.75,
                child: RouteStops(
                  origen: servicio.origen?.direccion,
                  destino: servicio.destino?.direccion,
                  compact: true,
                ),
              ),
              if (estado != null) ...[
                const SizedBox(height: AppSpacing.xxs),
                StatusBadge(estado: estado),
              ],
            ],
          ),
        ),
      ],
    );
  }
}
