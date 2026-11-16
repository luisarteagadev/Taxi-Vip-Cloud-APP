import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:taxivip_driver/core/theme/app_spacing.dart';
import 'package:taxivip_driver/core/theme/app_text_styles.dart';
import 'package:taxivip_driver/presentation/home/horario_hoy.dart';
import 'package:taxivip_driver/presentation/services/oferta_card.dart';
import 'package:taxivip_driver/presentation/widgets/ui/drawer_page.dart';
import 'package:taxivip_driver/presentation/widgets/ui/section.dart';
import 'package:taxivip_driver/providers/conductor_providers.dart';
import 'package:taxivip_driver/providers/horario_providers.dart';
import 'package:taxivip_driver/providers/ofertas_providers.dart';

class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final resumen = ref.watch(resumenHoyProvider);
    // Mientras carga: "…"; si falla: "—" (se reintenta deslizando hacia abajo).
    String valor(String Function(ResumenHoy r) formato) => resumen.when(
      data: formato,
      loading: () => '…',
      error: (_, _) => '—',
    );

    return DrawerPage(
      title: 'Inicio',
      isHome: true,
      body: RefreshIndicator(
        onRefresh: () {
          ref
            ..invalidate(misOfertasProvider)
            ..invalidate(horarioHoyProvider);
          return ref.refresh(resumenHoyProvider.future);
        },
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
          children: [
            // La oferta vigente, si hay: lo primero que ve al abrir la app.
            const Padding(
              padding: EdgeInsets.only(top: AppSpacing.md),
              child: OfertasActivas(),
            ),
            // Su estado real y el horario de hoy (lo elige una vez al día).
            const HorarioHoyCard(),
            Section(
              title: 'Hoy',
              spacing: 0,
              children: [
                _Cifra(
                  label: 'Servicios',
                  value: valor((r) => '${r.servicios}'),
                ),
                const Divider(),
                _Cifra(
                  label: 'Ingresos',
                  value: valor((r) => 'S/ ${r.ingresos.toStringAsFixed(2)}'),
                ),
                if (resumen.hasError) ...[
                  const SizedBox(height: AppSpacing.xs),
                  Text(
                    'No se pudo cargar el resumen. Desliza hacia abajo para '
                    'reintentar.',
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ],
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// Fila de cifra del día: rótulo a la izquierda, cifra de placa a la derecha.
class _Cifra extends StatelessWidget {
  const _Cifra({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return MergeSemantics(
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: AppSpacing.md),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.baseline,
          textBaseline: TextBaseline.alphabetic,
          children: [
            Expanded(child: Text(label, style: textTheme.titleMedium)),
            Text(
              value,
              style: AppTextStyles.plate(
                34,
                color: Theme.of(context).colorScheme.onSurface,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
