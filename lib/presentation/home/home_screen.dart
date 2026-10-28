import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:taxivip_driver/core/theme/app_colors.dart';
import 'package:taxivip_driver/core/theme/app_spacing.dart';
import 'package:taxivip_driver/core/theme/app_text_styles.dart';
import 'package:taxivip_driver/presentation/services/oferta_card.dart';
import 'package:taxivip_driver/presentation/widgets/ui/drawer_page.dart';
import 'package:taxivip_driver/presentation/widgets/ui/section.dart';
import 'package:taxivip_driver/providers/conductor_providers.dart';
import 'package:taxivip_driver/providers/ofertas_providers.dart';

class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({super.key});

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen> {
  // TODO(fase-2): conectar con `conductores.disponible` y ubicación real.
  bool _disponible = false;

  @override
  Widget build(BuildContext context) {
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
          ref.invalidate(misOfertasProvider);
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
            _Disponibilidad(
              disponible: _disponible,
              onChanged: (value) => setState(() => _disponible = value),
            ),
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

/// Estado del turno: disponible / no disponible (interruptor local). Toda la
/// fila se toca.
class _Disponibilidad extends StatelessWidget {
  const _Disponibilidad({required this.disponible, required this.onChanged});

  final bool disponible;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final palette = context.palette;

    return MergeSemantics(
      child: InkWell(
        onTap: () => onChanged(!disponible),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: AppSpacing.lg),
          child: Row(
            children: [
              // Marca de estado: cuadro lleno verde si está disponible.
              Container(
                width: 12,
                height: 12,
                decoration: BoxDecoration(
                  color: disponible ? palette.success : null,
                  border: disponible
                      ? null
                      : Border.all(color: palette.textMuted, width: 2),
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      disponible ? 'Disponible' : 'No disponible',
                      style: textTheme.headlineSmall,
                    ),
                    const SizedBox(height: 2),
                    Text('Última ubicación: —', style: textTheme.bodySmall),
                  ],
                ),
              ),
              Switch(value: disponible, onChanged: onChanged),
            ],
          ),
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
