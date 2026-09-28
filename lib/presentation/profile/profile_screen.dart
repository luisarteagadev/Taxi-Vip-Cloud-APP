import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:taxivip_driver/core/theme/app_colors.dart';
import 'package:taxivip_driver/core/theme/app_spacing.dart';
import 'package:taxivip_driver/data/models/conductor_perfil.dart';
import 'package:taxivip_driver/presentation/widgets/app_drawer.dart';
import 'package:taxivip_driver/presentation/widgets/ui/drawer_page.dart';
import 'package:taxivip_driver/presentation/widgets/ui/info_tile.dart';
import 'package:taxivip_driver/presentation/widgets/ui/section_card.dart';
import 'package:taxivip_driver/presentation/widgets/ui/state_views.dart';
import 'package:taxivip_driver/presentation/widgets/ui/status_badge.dart';
import 'package:taxivip_driver/providers/auth_providers.dart';
import 'package:taxivip_driver/providers/conductor_providers.dart';

/// Ficha del conductor: datos personales, turno y vehículo. Solo lectura:
/// los cambios los hace la central desde el panel.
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
        data: (conductor) => RefreshIndicator(
          onRefresh: () => ref.refresh(currentConductorProvider.future),
          child: ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: AppSpacing.page,
            children: [
              _ProfileHeader(conductor: conductor),
              const SizedBox(height: AppSpacing.md),
              SectionCard(
                title: 'Datos personales',
                children: [
                  InfoTile(
                    icon: Icons.person_outline_rounded,
                    label: 'Nombres y apellidos',
                    value: conductor.nombreCompleto,
                  ),
                  InfoTile(
                    icon: Icons.badge_outlined,
                    label: 'DNI',
                    value: conductor.dni,
                  ),
                  InfoTile(
                    icon: Icons.phone_outlined,
                    label: 'Teléfono',
                    value: conductor.telefono,
                  ),
                  InfoTile(
                    icon: Icons.mail_outline_rounded,
                    label: 'Correo',
                    value: conductor.correo,
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.md),
              SectionCard(
                title: 'Turno',
                children: [
                  InfoTile(
                    icon: Icons.schedule_rounded,
                    iconColor: context.palette.info,
                    label: conductor.turno?.nombre ?? 'Turno',
                    value: conductor.turno == null
                        ? 'Sin turno asignado'
                        : conductor.turno!.horario,
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.md),
              _VehicleSection(vehiculo: conductor.vehiculo),
              const SizedBox(height: AppSpacing.md),
              Text(
                'Para cambiar tus datos, comunícate con la central.',
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.bodySmall,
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
          ),
        ),
      ),
    );
  }
}

class _ProfileHeader extends StatelessWidget {
  const _ProfileHeader({required this.conductor});

  final ConductorPerfil conductor;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final palette = context.palette;
    final nombre = conductor.nombreCompleto;
    final calificacion = conductor.calificacion;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: Row(
          children: [
            DriverAvatar(
              nombres: nombre,
              fotoUrl: conductor.fotoUrl,
              size: 64,
            ),
            const SizedBox(width: AppSpacing.md),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(nombre ?? 'Conductor', style: textTheme.titleLarge),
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
                        calificacion?.toStringAsFixed(1) ?? '—',
                        style: textTheme.labelLarge,
                      ),
                      const SizedBox(width: AppSpacing.xs),
                      Text('· Conductor', style: textTheme.bodySmall),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.xs),
                  if (conductor.habilitado)
                    AppBadge(
                      label: 'Habilitado',
                      icon: Icons.check_circle_outline_rounded,
                      color: palette.success,
                    )
                  else
                    AppBadge(
                      label: 'Inhabilitado',
                      icon: Icons.block_rounded,
                      color: Theme.of(context).colorScheme.error,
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

class _VehicleSection extends StatelessWidget {
  const _VehicleSection({required this.vehiculo});

  final VehiculoPerfil? vehiculo;

  static String _tipo(String tipo) => switch (tipo) {
    'auto' => 'Auto',
    'camioneta' => 'Camioneta',
    'van' => 'Van',
    'coaster' => 'Coaster',
    _ => tipo,
  };

  @override
  Widget build(BuildContext context) {
    final v = vehiculo;
    if (v == null) {
      return const SectionCard(
        title: 'Vehículo',
        children: [
          InfoTile(
            icon: Icons.directions_car_outlined,
            label: 'Vehículo',
            value: 'Sin vehículo registrado',
          ),
        ],
      );
    }

    final aire = v.aireAcondicionado;
    return SectionCard(
      title: 'Vehículo',
      children: [
        InfoTile(
          icon: Icons.pin_outlined,
          label: 'Placa',
          value: v.placa,
        ),
        InfoTile(
          icon: Icons.directions_car_outlined,
          label: 'Marca, modelo y año',
          value: v.descripcion,
        ),
        InfoTile(
          icon: Icons.palette_outlined,
          label: 'Color',
          value: v.color,
        ),
        InfoTile(
          icon: Icons.airport_shuttle_outlined,
          label: 'Tipo',
          value: v.tipo == null ? null : _tipo(v.tipo!),
        ),
        InfoTile(
          icon: Icons.ac_unit_rounded,
          label: 'Aire acondicionado',
          value: aire == null ? null : (aire ? 'Sí' : 'No'),
        ),
      ],
    );
  }
}
