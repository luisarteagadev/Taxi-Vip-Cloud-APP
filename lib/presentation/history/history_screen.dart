import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:taxivip_driver/core/theme/app_colors.dart';
import 'package:taxivip_driver/core/theme/app_spacing.dart';
import 'package:taxivip_driver/core/theme/app_text_styles.dart';
import 'package:taxivip_driver/data/models/servicio.dart';
import 'package:taxivip_driver/presentation/widgets/ui/app_snackbar.dart';
import 'package:taxivip_driver/presentation/widgets/ui/drawer_page.dart';
import 'package:taxivip_driver/presentation/widgets/ui/route_stops.dart';
import 'package:taxivip_driver/presentation/widgets/ui/state_views.dart';
import 'package:taxivip_driver/presentation/widgets/ui/status_badge.dart';
import 'package:taxivip_driver/presentation/widgets/ui/tap_card.dart';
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
          return _HistoryRow(
            servicio: servicio,
            onTap: () => context.push('/historial/${servicio.id}'),
          );
        },
      ),
    );
  }
}

/// Fila de un servicio pasado: hora y día, estado, recorrido y lo que
/// recibió el conductor, con la cifra alineada a la derecha.
class _HistoryRow extends StatelessWidget {
  const _HistoryRow({required this.servicio, required this.onTap});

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
    final palette = context.palette;
    final onSurface = Theme.of(context).colorScheme.onSurface;
    final fecha = servicio.terminadoEn ?? servicio.fechaHoraRecojo;
    final estado = servicio.estado;
    final tipo = servicio.tipoServicio;
    final pago = servicio.pagoConductor;
    final medio = servicio.medioPago;

    return TapCard(
      onTap: onTap,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            children: [
              Text(
                fecha == null ? '—' : _hora.format(fecha),
                style: AppTextStyles.plate(26, color: onSurface),
              ),
              if (fecha != null) ...[
                const SizedBox(width: AppSpacing.xs),
                Text(_dia(fecha), style: textTheme.bodySmall),
              ],
              const Spacer(),
              Text(
                pago == null ? '—' : 'S/ ${pago.toStringAsFixed(2)}',
                style: AppTextStyles.plate(
                  26,
                  color: pago == null ? palette.textMuted : onSurface,
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.xs),
          Row(
            children: [
              if (estado != null) Flexible(child: StatusBadge(estado: estado)),
              if (tipo != null && tipo.isNotEmpty) ...[
                const SizedBox(width: AppSpacing.sm),
                Flexible(child: ServiceTypeBadge(tipo: tipo)),
              ],
              const Spacer(),
              Text(
                medio == null ? 'Recibiste' : medioPagoLabel(medio),
                style: textTheme.bodySmall,
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          RouteStops(
            origen: servicio.origen?.direccion,
            destino: servicio.destino?.direccion,
            compact: true,
          ),
        ],
      ),
    );
  }
}
