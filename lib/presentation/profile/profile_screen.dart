import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:taxivip_driver/core/theme/app_colors.dart';
import 'package:taxivip_driver/core/theme/app_spacing.dart';
import 'package:taxivip_driver/data/models/conductor_perfil.dart';
import 'package:taxivip_driver/presentation/widgets/app_drawer.dart';
import 'package:taxivip_driver/presentation/widgets/ui/drawer_page.dart';
import 'package:taxivip_driver/presentation/widgets/ui/info_tile.dart';
import 'package:taxivip_driver/presentation/widgets/ui/plate.dart';
import 'package:taxivip_driver/presentation/widgets/ui/section.dart';
import 'package:taxivip_driver/presentation/widgets/ui/state_views.dart';
import 'package:taxivip_driver/presentation/widgets/ui/status_badge.dart';
import 'package:taxivip_driver/providers/auth_providers.dart';
import 'package:taxivip_driver/providers/conductor_providers.dart';
import 'package:taxivip_driver/providers/theme_providers.dart';

/// Ficha del conductor: vehículo, turno y datos personales. Solo lectura:
/// los cambios los hace la central desde el panel. Aquí también se elige el
/// tema de la app.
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
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.md,
              AppSpacing.lg,
              AppSpacing.md,
              AppSpacing.xl,
            ),
            children: [
              _ProfileHeader(conductor: conductor),
              const SizedBox(height: AppSpacing.lg),
              _VehicleSection(vehiculo: conductor.vehiculo),
              Section(
                title: 'Turno',
                children: [
                  InfoTile(
                    label: conductor.turno?.nombre ?? 'Turno',
                    value: conductor.turno == null
                        ? 'Sin turno asignado'
                        : conductor.turno!.horario,
                  ),
                ],
              ),
              Section(
                title: 'Datos personales',
                children: [
                  InfoTile(
                    label: 'Nombres y apellidos',
                    value: conductor.nombreCompleto,
                  ),
                  InfoTile(label: 'DNI', value: conductor.dni),
                  InfoTile(label: 'Teléfono', value: conductor.telefono),
                  InfoTile(label: 'Correo', value: conductor.correo),
                  Text(
                    'Para cambiar tus datos, comunícate con la central.',
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ],
              ),
              const _TemaSection(),
              const SizedBox(height: AppSpacing.md),
              OutlinedButton.icon(
                onPressed: () =>
                    ref.read(authControllerProvider.notifier).signOut(),
                icon: const Icon(Icons.logout_rounded),
                label: const Text('Cerrar sesión'),
                style: OutlinedButton.styleFrom(
                  foregroundColor: Theme.of(context).colorScheme.error,
                  side: BorderSide(color: Theme.of(context).colorScheme.error),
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

    return Row(
      children: [
        DriverAvatar(nombres: nombre, fotoUrl: conductor.fotoUrl, size: 64),
        const SizedBox(width: AppSpacing.md),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(nombre ?? 'Conductor', style: textTheme.headlineSmall),
              const SizedBox(height: AppSpacing.xxs),
              Row(
                children: [
                  Icon(Icons.star_rounded, size: 18, color: palette.warning),
                  const SizedBox(width: AppSpacing.xxs),
                  Text(
                    calificacion?.toStringAsFixed(1) ?? '—',
                    style: textTheme.labelLarge,
                  ),
                  const SizedBox(width: AppSpacing.md),
                  Flexible(
                    child: conductor.habilitado
                        ? AppBadge(label: 'Habilitado', color: palette.success)
                        : AppBadge(
                            label: 'Inhabilitado',
                            color: Theme.of(context).colorScheme.error,
                          ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }
}

/// El vehículo encabezado por su placa: es como lo reconoce el pasajero.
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
      return const Section(
        title: 'Vehículo',
        children: [
          InfoTile(label: 'Vehículo', value: 'Sin vehículo registrado'),
        ],
      );
    }

    final aire = v.aireAcondicionado;
    final placa = v.placa;
    return Section(
      title: 'Vehículo',
      children: [
        Row(
          children: [
            if (placa != null && placa.isNotEmpty) ...[
              Plate(caption: 'Placa', figure: placa),
              const SizedBox(width: AppSpacing.md),
            ],
            Expanded(
              child: InfoTile(
                label: 'Marca, modelo y año',
                value: v.descripcion,
              ),
            ),
          ],
        ),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(child: InfoTile(label: 'Color', value: v.color)),
            Expanded(
              child: InfoTile(
                label: 'Tipo',
                value: v.tipo == null ? null : _tipo(v.tipo!),
              ),
            ),
            Expanded(
              child: InfoTile(
                label: 'Aire acond.',
                value: aire == null ? null : (aire ? 'Sí' : 'No'),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

/// Tema de la app: oscuro (por defecto), claro o el del celular.
class _TemaSection extends ConsumerWidget {
  const _TemaSection();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final mode = ref.watch(themeModeProvider);

    return Section(
      title: 'Pantalla',
      children: [
        SegmentedButton<ThemeMode>(
          showSelectedIcon: false,
          segments: const [
            ButtonSegment(value: ThemeMode.dark, label: Text('Oscuro')),
            ButtonSegment(value: ThemeMode.light, label: Text('Claro')),
            ButtonSegment(value: ThemeMode.system, label: Text('Del celular')),
          ],
          selected: {mode},
          onSelectionChanged: (s) =>
              unawaited(ref.read(themeModeProvider.notifier).set(s.first)),
        ),
      ],
    );
  }
}
