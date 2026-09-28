import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:taxivip_driver/core/theme/app_colors.dart';
import 'package:taxivip_driver/core/theme/app_spacing.dart';
import 'package:taxivip_driver/data/models/servicio.dart';
import 'package:taxivip_driver/presentation/widgets/ui/app_snackbar.dart';
import 'package:taxivip_driver/presentation/widgets/ui/drawer_page.dart';
import 'package:taxivip_driver/presentation/widgets/ui/route_stops.dart';
import 'package:taxivip_driver/presentation/widgets/ui/state_views.dart';
import 'package:taxivip_driver/presentation/widgets/ui/status_badge.dart';
import 'package:taxivip_driver/providers/historial_providers.dart';
import 'package:taxivip_driver/services/backend_api.dart';

/// Servicios pasados del conductor (finalizados y cancelados), con filtros
/// por periodo y estado. Al tocar uno se abre su detalle.
class HistoryScreen extends ConsumerWidget {
  const HistoryScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final historialAsync = ref.watch(historialProvider);

    return DrawerPage(
      title: 'Historial',
      body: Column(
        children: [
          const _Filtros(),
          Expanded(
            child: RefreshIndicator(
              onRefresh: () => ref.refresh(historialProvider.future),
              child: historialAsync.when(
                // Al cambiar un filtro se muestra el esqueleto, no la lista
                // anterior con otro filtro.
                skipLoadingOnRefresh: false,
                loading: () => ListView(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.md,
                  ),
                  children: const [SkeletonList()],
                ),
                error: (error, _) => ErrorState(
                  title: 'No se pudo cargar el historial',
                  message: error is BackendException
                      ? error.mensaje
                      : 'Revisa tu conexión e intenta de nuevo.',
                  onRetry: () => ref.invalidate(historialProvider),
                ),
                data: (historial) => historial.items.isEmpty
                    ? const EmptyState(
                        icon: Icons.history_rounded,
                        title: 'Sin servicios en este periodo',
                        message:
                            'Prueba con otro periodo o estado. Desliza hacia '
                            'abajo para actualizar.',
                      )
                    : _Lista(historial: historial),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Chips de periodo y de estado.
class _Filtros extends ConsumerWidget {
  const _Filtros();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final filtro = ref.watch(historialFiltroProvider);
    final notifier = ref.read(historialFiltroProvider.notifier);

    Widget fila<T>(
      List<T> valores,
      T actual,
      String Function(T) label,
      void Function(T) onSelected,
    ) {
      return SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
        child: Row(
          children: [
            for (final valor in valores) ...[
              if (valor != valores.first) const SizedBox(width: AppSpacing.xs),
              ChoiceChip(
                label: Text(label(valor)),
                selected: valor == actual,
                onSelected: (_) => onSelected(valor),
              ),
            ],
          ],
        ),
      );
    }

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
      child: Column(
        children: [
          fila(
            RangoHistorial.values,
            filtro.rango,
            (r) => r.label,
            notifier.setRango,
          ),
          const SizedBox(height: AppSpacing.xs),
          fila(
            EstadoHistorial.values,
            filtro.estado,
            (e) => e.label,
            notifier.setEstado,
          ),
        ],
      ),
    );
  }
}

class _Lista extends ConsumerWidget {
  const _Lista({required this.historial});

  final HistorialEstado historial;

  Future<void> _cargarMas(BuildContext context, WidgetRef ref) async {
    try {
      await ref.read(historialProvider.notifier).cargarMas();
    } on BackendException catch (e) {
      if (context.mounted) {
        showAppSnackBar(context, e.mensaje, type: SnackType.error);
      }
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final items = historial.items;

    return NotificationListener<ScrollNotification>(
      // Cerca del final carga la siguiente página sola.
      onNotification: (n) {
        if (historial.hayMas &&
            !historial.cargandoMas &&
            n.metrics.extentAfter < 400) {
          unawaited(_cargarMas(context, ref));
        }
        return false;
      },
      child: ListView.separated(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.md,
          0,
          AppSpacing.md,
          AppSpacing.xl,
        ),
        itemCount: items.length + (historial.hayMas ? 1 : 0),
        separatorBuilder: (_, _) => const SizedBox(height: AppSpacing.sm),
        itemBuilder: (context, index) {
          if (index == items.length) {
            return Center(
              child: historial.cargandoMas
                  ? const Padding(
                      padding: EdgeInsets.all(AppSpacing.md),
                      child: CircularProgressIndicator(),
                    )
                  : TextButton(
                      onPressed: () => unawaited(_cargarMas(context, ref)),
                      child: const Text('Cargar más'),
                    ),
            );
          }
          final servicio = items[index];
          return _HistoryCard(
            servicio: servicio,
            onTap: () => context.push('/historial/${servicio.id}'),
          );
        },
      ),
    );
  }
}

class _HistoryCard extends StatelessWidget {
  const _HistoryCard({required this.servicio, required this.onTap});

  static final _hora = DateFormat('HH:mm');
  static final _fecha = DateFormat('dd/MM/yyyy');

  final Servicio servicio;
  final VoidCallback onTap;

  /// "Hoy" / "Ayer" o la fecha.
  static String _dia(DateTime fecha) {
    final hoy = DateUtils.dateOnly(DateTime.now());
    final diff = hoy.difference(DateUtils.dateOnly(fecha)).inDays;
    if (diff == 0) return 'Hoy';
    if (diff == 1) return 'Ayer';
    return _fecha.format(fecha);
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final colorScheme = Theme.of(context).colorScheme;
    final fecha = servicio.terminadoEn ?? servicio.fechaHoraRecojo;
    final estado = servicio.estado;
    final tipo = servicio.tipoServicio;
    final pago = servicio.pagoConductor;
    final medio = servicio.medioPago;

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
                    Icons.account_balance_wallet_outlined,
                    size: 18,
                    color: context.palette.success,
                  ),
                  const SizedBox(width: AppSpacing.xs),
                  Expanded(
                    child: Text(
                      [
                        if (pago != null)
                          'Recibiste S/ ${pago.toStringAsFixed(2)}'
                        else
                          'Monto no disponible',
                        if (medio != null) medioPagoLabel(medio),
                      ].join(' · '),
                      style: textTheme.labelLarge,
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
