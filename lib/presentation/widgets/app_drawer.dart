import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:taxivip_driver/core/theme/app_colors.dart';
import 'package:taxivip_driver/core/theme/app_spacing.dart';
import 'package:taxivip_driver/flavors.dart';
import 'package:taxivip_driver/providers/auth_providers.dart';
import 'package:taxivip_driver/providers/conductor_providers.dart';

/// Menú lateral principal. Cada entrada es una sección de primer nivel y se
/// navega con `go` (reemplaza la pantalla, no apila).
class AppDrawer extends ConsumerWidget {
  const AppDrawer({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final location = GoRouterState.of(context).matchedLocation;
    final textTheme = Theme.of(context).textTheme;

    return NavigationDrawer(
      selectedIndex: _sections.indexWhere((s) => s.route == location),
      onDestinationSelected: (index) {
        final section = _sections[index];
        Navigator.of(context).pop();
        if (section.route != null && section.route != location) {
          context.go(section.route!);
        }
      },
      footer: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.sm,
            0,
            AppSpacing.sm,
            AppSpacing.sm,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Divider(),
              const SizedBox(height: AppSpacing.xs),
              ListTile(
                leading: Icon(
                  Icons.logout_rounded,
                  color: Theme.of(context).colorScheme.error,
                ),
                title: Text(
                  'Cerrar sesión',
                  style: textTheme.labelLarge?.copyWith(
                    color: Theme.of(context).colorScheme.error,
                  ),
                ),
                onTap: () {
                  Navigator.of(context).pop();
                  unawaited(
                    ref.read(authControllerProvider.notifier).signOut(),
                  );
                },
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.md,
                  AppSpacing.xs,
                  AppSpacing.md,
                  0,
                ),
                child: Text(
                  F.title,
                  style: textTheme.labelSmall?.copyWith(
                    color: context.palette.textMuted,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
      children: [
        const _DrawerHeader(),
        Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.xxl,
            AppSpacing.xs,
            AppSpacing.xxl,
            AppSpacing.xs,
          ),
          child: Text(
            'MENÚ',
            style: textTheme.labelSmall?.copyWith(
              color: context.palette.textMuted,
              letterSpacing: 1,
            ),
          ),
        ),
        for (final section in _sections)
          NavigationDrawerDestination(
            icon: Icon(section.icon),
            selectedIcon: Icon(section.selectedIcon),
            label: section.route == null
                ? Row(
                    children: [
                      Text(section.label),
                      const SizedBox(width: AppSpacing.xs),
                      const _SoonTag(),
                    ],
                  )
                : Text(section.label),
            enabled: section.route != null,
          ),
      ],
    );
  }
}

/// Marca las secciones que todavía no existen (deshabilitadas).
class _SoonTag extends StatelessWidget {
  const _SoonTag();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
      decoration: BoxDecoration(
        color: context.palette.surfaceMuted,
        borderRadius: AppRadius.smAll,
      ),
      child: Text(
        'Pronto',
        style: Theme.of(context).textTheme.labelSmall?.copyWith(
          color: context.palette.textMuted,
        ),
      ),
    );
  }
}

class _Section {
  const _Section({
    required this.label,
    required this.icon,
    required this.selectedIcon,
    this.route,
  });

  final String label;
  final IconData icon;
  final IconData selectedIcon;

  /// `null` mientras el módulo no esté implementado (se muestra deshabilitado).
  final String? route;
}

const _sections = [
  _Section(
    label: 'Inicio',
    icon: Icons.home_outlined,
    selectedIcon: Icons.home_rounded,
    route: '/home',
  ),
  _Section(
    label: 'Servicios',
    icon: Icons.local_taxi_outlined,
    selectedIcon: Icons.local_taxi_rounded,
    route: '/services',
  ),
  _Section(
    label: 'Navegación',
    icon: Icons.map_outlined,
    selectedIcon: Icons.map_rounded,
    route: '/navigation',
  ),
  // TODO(earnings): habilitar cuando exista el módulo de ingresos.
  _Section(
    label: 'Ingresos del día',
    icon: Icons.payments_outlined,
    selectedIcon: Icons.payments_rounded,
  ),
  _Section(
    label: 'Historial',
    icon: Icons.history_rounded,
    selectedIcon: Icons.history_rounded,
    route: '/history',
  ),
  _Section(
    label: 'Perfil',
    icon: Icons.person_outline_rounded,
    selectedIcon: Icons.person_rounded,
    route: '/profile',
  ),
];

class _DrawerHeader extends ConsumerWidget {
  const _DrawerHeader();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final textTheme = Theme.of(context).textTheme;
    final conductor = ref.watch(currentConductorProvider).value;
    final nombres = conductor?.nombreCompleto;

    return SafeArea(
      bottom: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.xl,
          AppSpacing.xl,
          AppSpacing.xl,
          AppSpacing.md,
        ),
        child: Row(
          children: [
            DriverAvatar(nombres: nombres, fotoUrl: conductor?.fotoUrl),
            const SizedBox(width: AppSpacing.sm),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    nombres ?? 'Conductor',
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: textTheme.titleMedium,
                  ),
                  Text('Conductor · Taxi Vip Perú', style: textTheme.bodySmall),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Avatar del conductor (menú lateral y perfil): su foto si tiene, y si no
/// (o mientras carga o si falla) sus iniciales.
class DriverAvatar extends StatelessWidget {
  const DriverAvatar({
    required this.nombres,
    this.fotoUrl,
    this.size = 48,
    super.key,
  });

  final String? nombres;
  final String? fotoUrl;
  final double size;

  static String initials(String? nombres) {
    final parts = (nombres ?? '')
        .trim()
        .split(RegExp(r'\s+'))
        .where((p) => p.isNotEmpty)
        .take(2);
    if (parts.isEmpty) return '?';
    return parts.map((p) => p[0].toUpperCase()).join();
  }

  @override
  Widget build(BuildContext context) {
    final primary = Theme.of(context).colorScheme.primary;
    final foto = fotoUrl;
    return CircleAvatar(
      radius: size / 2,
      backgroundColor: primary.withValues(alpha: 0.12),
      foregroundImage: foto == null ? null : NetworkImage(foto),
      onForegroundImageError: foto == null ? null : (_, _) {},
      child: Text(
        initials(nombres),
        style: Theme.of(context).textTheme.titleMedium?.copyWith(
          color: primary,
          fontSize: size * 0.36,
        ),
      ),
    );
  }
}
