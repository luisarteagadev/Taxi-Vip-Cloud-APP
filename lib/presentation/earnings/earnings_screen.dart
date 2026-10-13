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
import 'package:taxivip_driver/presentation/widgets/ui/plate.dart';
import 'package:taxivip_driver/presentation/widgets/ui/route_stops.dart';
import 'package:taxivip_driver/presentation/widgets/ui/section.dart';
import 'package:taxivip_driver/presentation/widgets/ui/state_views.dart';
import 'package:taxivip_driver/presentation/widgets/ui/status_badge.dart';
import 'package:taxivip_driver/presentation/widgets/ui/tap_card.dart';
import 'package:taxivip_driver/providers/ingresos_providers.dart';
import 'package:taxivip_driver/services/backend_api.dart';

/// "S/ 12.50", con espacios que no se parten al final de una línea.
String _soles(double monto) => 'S/ ${monto.toStringAsFixed(2)}';

/// Ingresos de hoy: lo que le queda al conductor (la placa), cómo se llega
/// a esa cifra (cobrado a clientes menos la comisión) y los servicios que la
/// forman, cada uno con su tarifa, comisión y neto.
class EarningsScreen extends ConsumerWidget {
  const EarningsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final ingresosAsync = ref.watch(ingresosHoyProvider);

    return DrawerPage(
      title: 'Ingresos del día',
      body: RefreshIndicator(
        onRefresh: () => ref.refresh(ingresosHoyProvider.future),
        child: ingresosAsync.when(
          loading: () => ListView(
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
            children: const [SkeletonList()],
          ),
          error: (error, _) => ErrorState(
            title: 'No se pudieron cargar tus ingresos',
            message: error is BackendException
                ? error.mensaje
                : 'Revisa tu conexión e intenta de nuevo.',
            onRetry: () => ref.invalidate(ingresosHoyProvider),
          ),
          data: (ingresos) => ingresos.items.isEmpty
              ? const EmptyState(
                  icon: Icons.payments_outlined,
                  title: 'Aún no tienes ingresos hoy',
                  message:
                      'Aquí verás lo que ganas con cada servicio que '
                      'termines. Desliza hacia abajo para actualizar.',
                )
              : _Contenido(ingresos: ingresos),
        ),
      ),
    );
  }
}

class _Contenido extends StatelessWidget {
  const _Contenido({required this.ingresos});

  final IngresosHoy ingresos;

  static const _dias = [
    'lunes',
    'martes',
    'miércoles',
    'jueves',
    'viernes',
    'sábado',
    'domingo',
  ];
  static const _meses = [
    'enero',
    'febrero',
    'marzo',
    'abril',
    'mayo',
    'junio',
    'julio',
    'agosto',
    'septiembre',
    'octubre',
    'noviembre',
    'diciembre',
  ];

  /// "lunes 13 de octubre" (la app no carga el locale `es` de intl).
  static String _fecha(DateTime d) =>
      '${_dias[d.weekday - 1]} ${d.day} de ${_meses[d.month - 1]}';

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final palette = context.palette;

    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.md,
        0,
        AppSpacing.md,
        AppSpacing.xl,
      ),
      children: [
        if (ingresosDeEjemplo) const _AvisoEjemplo(),
        // Cabecera: el día y la cifra que manda.
        Padding(
          padding: const EdgeInsets.symmetric(vertical: AppSpacing.lg),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'HOY · ${_fecha(DateTime.now()).toUpperCase()}',
                style: AppTextStyles.caps(
                  textTheme.labelSmall,
                )?.copyWith(color: palette.textSecondary),
              ),
              const SizedBox(height: AppSpacing.sm),
              Plate(
                caption: 'Ganaste hoy',
                figure: _soles(ingresos.netoTotal),
              ),
            ],
          ),
        ),
        Section(
          title: 'Resumen',
          spacing: 0,
          children: [
            _Fila(label: 'Servicios', valor: '${ingresos.servicios}'),
            _Fila(
              label: 'Cobrado a clientes',
              valor: _soles(ingresos.tarifaTotal),
            ),
            _Fila(
              label: 'Comisión de la empresa',
              valor: '− ${_soles(ingresos.comisionTotal)}',
            ),
            if (ingresos.efectivoCobrado > 0) ...[
              const SizedBox(height: AppSpacing.sm),
              _EfectivoEnMano(monto: ingresos.efectivoCobrado),
            ],
          ],
        ),
        Section(
          title: 'Servicios de hoy',
          spacing: AppSpacing.sm,
          children: [
            for (final servicio in ingresos.items)
              _ServicioIngreso(
                servicio: servicio,
                onTap: () {
                  if (ingresosDeEjemplo) {
                    showAppSnackBar(
                      context,
                      'Es un servicio de ejemplo: no tiene detalle.',
                    );
                    return;
                  }
                  unawaited(context.push('/historial/${servicio.id}'));
                },
              ),
          ],
        ),
      ],
    );
  }
}

/// Avisa que las cifras no son reales mientras el backend no tenga la ruta.
class _AvisoEjemplo extends StatelessWidget {
  const _AvisoEjemplo();

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final textTheme = Theme.of(context).textTheme;

    return Padding(
      padding: const EdgeInsets.only(top: AppSpacing.md),
      child: DecoratedBox(
        decoration: BoxDecoration(
          border: Border(left: BorderSide(color: palette.warning, width: 3)),
        ),
        child: Padding(
          padding: const EdgeInsets.only(left: AppSpacing.sm),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'DATOS DE EJEMPLO',
                style: AppTextStyles.caps(
                  textTheme.labelSmall,
                )?.copyWith(color: palette.warning),
              ),
              const SizedBox(height: 2),
              Text(
                'Tus ingresos reales aparecerán aquí cuando el sistema '
                'esté listo.',
                style: textTheme.bodySmall,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Fila del resumen: rótulo a la izquierda, monto a la derecha.
class _Fila extends StatelessWidget {
  const _Fila({required this.label, required this.valor});

  final String label;
  final String valor;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final onSurface = Theme.of(context).colorScheme.onSurface;

    return MergeSemantics(
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.baseline,
          textBaseline: TextBaseline.alphabetic,
          children: [
            Expanded(
              child: Text(
                label,
                style: textTheme.bodyLarge,
              ),
            ),
            Text(
              valor,
              style: AppTextStyles.plate(22, color: onSurface),
            ),
          ],
        ),
      ),
    );
  }
}

/// El efectivo que el conductor tiene en la mano (ámbar: incluye la
/// comisión que debe rendir a la empresa).
class _EfectivoEnMano extends StatelessWidget {
  const _EfectivoEnMano({required this.monto});

  final double monto;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final textTheme = Theme.of(context).textTheme;

    return MergeSemantics(
      child: Row(
        children: [
          Icon(Icons.payments_outlined, size: 20, color: palette.warning),
          const SizedBox(width: AppSpacing.xs),
          Expanded(
            child: Text(
              'Efectivo en mano',
              style: textTheme.titleSmall?.copyWith(color: palette.warning),
            ),
          ),
          Text(
            _soles(monto),
            style: AppTextStyles.plate(22, color: palette.warning),
          ),
        ],
      ),
    );
  }
}

/// Tarjeta de un servicio de hoy: hora y neto arriba, tipo y medio de pago,
/// cómo se llega al neto (tarifa, comisión, peajes) y el recorrido.
class _ServicioIngreso extends StatelessWidget {
  const _ServicioIngreso({required this.servicio, required this.onTap});

  static final _hora = DateFormat('HH:mm');

  final Servicio servicio;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final palette = context.palette;
    final onSurface = Theme.of(context).colorScheme.onSurface;
    final hora = servicio.terminadoEn;
    final neto = servicio.pagoConductor;
    final tarifa = servicio.tarifa;
    final comision = servicio.comision;
    final reembolsos = servicio.reembolsos ?? 0;
    final medio = servicio.medioPago;
    final tipo = servicio.tipoServicio;
    final cancelado = servicio.estado == 'cancelado';

    final desglose = [
      if (tarifa != null) 'Tarifa ${_soles(tarifa)}',
      if (comision != null) 'Comisión − ${_soles(comision)}',
      if (reembolsos > 0) 'Peajes ${_soles(reembolsos)}',
    ].join('  ·  ');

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
                hora == null ? '—' : _hora.format(hora),
                style: AppTextStyles.plate(26, color: onSurface),
              ),
              const Spacer(),
              Text(
                neto == null ? '—' : _soles(neto),
                style: AppTextStyles.plate(
                  26,
                  color: neto == null ? palette.textMuted : onSurface,
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.xs),
          Row(
            children: [
              // Un cancelado solo suma su cargo por anulación: se marca.
              // La etiqueta toma lo que deje el medio de pago.
              Expanded(
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: cancelado
                      ? const StatusBadge(estado: 'cancelado')
                      : (tipo != null && tipo.isNotEmpty)
                      ? ServiceTypeBadge(tipo: tipo)
                      : const SizedBox.shrink(),
                ),
              ),
              if (medio != null) ...[
                const SizedBox(width: AppSpacing.sm),
                Text(medioPagoLabel(medio), style: textTheme.bodySmall),
              ],
            ],
          ),
          if (desglose.isNotEmpty) ...[
            const SizedBox(height: AppSpacing.xs),
            Text(
              cancelado ? 'Anulación  ·  $desglose' : desglose,
              style: textTheme.bodySmall?.copyWith(
                color: palette.textSecondary,
              ),
            ),
          ],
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
