import 'package:flutter/material.dart';
import 'package:taxivip_driver/core/theme/app_colors.dart';
import 'package:taxivip_driver/core/theme/app_spacing.dart';
import 'package:taxivip_driver/presentation/widgets/ui/drawer_page.dart';
import 'package:taxivip_driver/presentation/widgets/ui/section_card.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  // TODO(fase-2): conectar con `conductores.disponible` y ubicación real.
  bool _disponible = false;

  @override
  Widget build(BuildContext context) {
    return DrawerPage(
      title: 'Inicio',
      isHome: true,
      body: ListView(
        padding: AppSpacing.page,
        children: [
          _AvailabilityCard(
            disponible: _disponible,
            onChanged: (value) => setState(() => _disponible = value),
          ),
          const SizedBox(height: AppSpacing.xl),
          const SectionHeader(title: 'Resumen de hoy'),
          Row(
            children: [
              Expanded(
                child: _StatCard(
                  icon: Icons.local_taxi_outlined,
                  color: Theme.of(context).colorScheme.primary,
                  label: 'Servicios de hoy',
                  value: '0',
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: _StatCard(
                  icon: Icons.payments_outlined,
                  color: context.palette.success,
                  label: 'Ingresos de hoy',
                  value: 'S/ 0.00',
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// Estado del turno: disponible / no disponible (interruptor local).
class _AvailabilityCard extends StatelessWidget {
  const _AvailabilityCard({required this.disponible, required this.onChanged});

  final bool disponible;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final palette = context.palette;
    final color = disponible ? palette.success : palette.textMuted;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.md),
        child: Row(
          children: [
            AnimatedContainer(
              duration: AppDurations.normal,
              width: 48,
              height: 48,
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.12),
                borderRadius: AppRadius.mdAll,
              ),
              child: Icon(
                disponible ? Icons.wifi_tethering : Icons.portable_wifi_off,
                color: color,
              ),
            ),
            const SizedBox(width: AppSpacing.sm),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    disponible ? 'Disponible' : 'No disponible',
                    style: textTheme.titleMedium,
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
    );
  }
}

class _StatCard extends StatelessWidget {
  const _StatCard({
    required this.icon,
    required this.color,
    required this.label,
    required this.value,
  });

  final IconData icon;
  final Color color;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.md),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.12),
                borderRadius: AppRadius.mdAll,
              ),
              child: Icon(icon, size: 20, color: color),
            ),
            const SizedBox(height: AppSpacing.sm),
            Text(label, style: textTheme.labelMedium),
            const SizedBox(height: AppSpacing.xxs),
            Text(value, style: textTheme.headlineSmall),
          ],
        ),
      ),
    );
  }
}
