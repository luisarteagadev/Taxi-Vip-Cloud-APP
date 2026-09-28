import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:taxivip_driver/core/theme/app_colors.dart';
import 'package:taxivip_driver/core/theme/app_spacing.dart';
import 'package:taxivip_driver/presentation/widgets/app_drawer.dart';
import 'package:taxivip_driver/presentation/widgets/ui/drawer_page.dart';
import 'package:taxivip_driver/presentation/widgets/ui/info_tile.dart';
import 'package:taxivip_driver/presentation/widgets/ui/section_card.dart';
import 'package:taxivip_driver/presentation/widgets/ui/state_views.dart';
import 'package:taxivip_driver/providers/auth_providers.dart';
import 'package:taxivip_driver/providers/conductor_providers.dart';

class ProfileScreen extends ConsumerWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final conductorAsync = ref.watch(currentConductorProvider);

    return DrawerPage(
      title: 'Perfil',
      body: conductorAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, _) => ErrorState(
          message: 'No se pudo cargar tu perfil. Intenta de nuevo más tarde.',
          onRetry: () => ref.invalidate(currentConductorProvider),
        ),
        data: (conductor) {
          final nombre = conductor['nombre_completo']?.toString();
          final calificacion = conductor['calificacion_promedio']?.toString();

          return ListView(
            padding: AppSpacing.page,
            children: [
              _ProfileHeader(nombre: nombre, calificacion: calificacion),
              const SizedBox(height: AppSpacing.md),
              SectionCard(
                title: 'Datos personales',
                children: [
                  InfoTile(
                    icon: Icons.person_outline_rounded,
                    label: 'Nombre',
                    value: nombre,
                  ),
                  InfoTile(
                    icon: Icons.badge_outlined,
                    label: 'DNI',
                    value: conductor['dni']?.toString(),
                  ),
                  InfoTile(
                    icon: Icons.phone_outlined,
                    label: 'Teléfono',
                    value: conductor['telefono']?.toString(),
                  ),
                  InfoTile(
                    icon: Icons.star_outline_rounded,
                    label: 'Calificación promedio',
                    value: calificacion,
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.xl),
              OutlinedButton.icon(
                onPressed: () =>
                    ref.read(authControllerProvider.notifier).signOut(),
                icon: const Icon(Icons.logout_rounded),
                label: const Text('Cerrar sesión'),
                style: OutlinedButton.styleFrom(
                  foregroundColor: Theme.of(context).colorScheme.error,
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _ProfileHeader extends StatelessWidget {
  const _ProfileHeader({required this.nombre, required this.calificacion});

  final String? nombre;
  final String? calificacion;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final palette = context.palette;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: Row(
          children: [
            DriverAvatar(nombres: nombre, size: 64),
            const SizedBox(width: AppSpacing.md),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    nombre == null || nombre!.isEmpty ? 'Conductor' : nombre!,
                    style: textTheme.titleLarge,
                  ),
                  const SizedBox(height: AppSpacing.xxs),
                  Row(
                    children: [
                      Icon(
                        Icons.star_rounded,
                        size: 18,
                        color: palette.warning,
                      ),
                      const SizedBox(width: AppSpacing.xxs),
                      Text(
                        calificacion ?? '—',
                        style: textTheme.labelLarge,
                      ),
                      const SizedBox(width: AppSpacing.xs),
                      Text('· Conductor', style: textTheme.bodySmall),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
