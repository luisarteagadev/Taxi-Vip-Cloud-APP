import 'package:flutter/material.dart';
import 'package:taxivip_driver/core/theme/app_colors.dart';
import 'package:taxivip_driver/core/theme/app_spacing.dart';

/// Vista centrada para "no hay datos". Es desplazable, así funciona dentro de
/// un `RefreshIndicator` (deslizar para refrescar).
class EmptyState extends StatelessWidget {
  const EmptyState({
    required this.icon,
    required this.title,
    this.message,
    this.action,
    this.iconColor,
    this.scrollable = true,
    super.key,
  });

  final IconData icon;
  final String title;
  final String? message;

  /// Botón opcional (p. ej. reintentar).
  final Widget? action;
  final Color? iconColor;

  /// false dentro de un `CustomScrollView` (lo pone en un sliver): así no
  /// anida otro scroll.
  final bool scrollable;

  @override
  Widget build(BuildContext context) {
    final content = Center(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.xxl),
        child: _content(context),
      ),
    );
    if (!scrollable) return content;

    return LayoutBuilder(
      builder: (context, constraints) => SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        child: ConstrainedBox(
          constraints: BoxConstraints(
            minHeight: constraints.maxHeight.isFinite
                ? constraints.maxHeight
                : 0,
          ),
          child: content,
        ),
      ),
    );
  }

  Widget _content(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final color = iconColor ?? Theme.of(context).colorScheme.primary;

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 64,
          height: 64,
          decoration: BoxDecoration(
            color: color.withValues(alpha: 0.1),
            shape: BoxShape.circle,
          ),
          child: Icon(icon, size: 30, color: color),
        ),
        const SizedBox(height: AppSpacing.md),
        Text(
          title,
          textAlign: TextAlign.center,
          style: textTheme.titleMedium,
        ),
        if (message != null) ...[
          const SizedBox(height: AppSpacing.xxs),
          Text(
            message!,
            textAlign: TextAlign.center,
            style: textTheme.bodyMedium,
          ),
        ],
        if (action != null) ...[
          const SizedBox(height: AppSpacing.lg),
          action!,
        ],
      ],
    );
  }
}

/// Error amigable con botón de reintentar opcional.
class ErrorState extends StatelessWidget {
  const ErrorState({
    required this.message,
    this.title = 'Algo salió mal',
    this.onRetry,
    this.scrollable = true,
    super.key,
  });

  final String title;
  final String message;
  final VoidCallback? onRetry;

  /// Ver [EmptyState.scrollable].
  final bool scrollable;

  @override
  Widget build(BuildContext context) {
    return EmptyState(
      scrollable: scrollable,
      icon: Icons.cloud_off_rounded,
      iconColor: Theme.of(context).colorScheme.error,
      title: title,
      message: message,
      action: onRetry == null
          ? null
          : OutlinedButton.icon(
              onPressed: onRetry,
              icon: const Icon(Icons.refresh_rounded, size: 18),
              label: const Text('Reintentar'),
              style: OutlinedButton.styleFrom(
                minimumSize: const Size(160, 44),
              ),
            ),
    );
  }
}

/// Bloque gris que late suavemente mientras carga el contenido real.
class Skeleton extends StatefulWidget {
  const Skeleton({
    this.width,
    this.height = 14,
    this.radius = AppRadius.sm,
    super.key,
  });

  final double? width;
  final double height;
  final double radius;

  @override
  State<Skeleton> createState() => _SkeletonState();
}

class _SkeletonState extends State<Skeleton>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 900),
  )..repeat(reverse: true);

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return FadeTransition(
      opacity: Tween<double>(begin: 0.5, end: 1).animate(
        CurvedAnimation(parent: _controller, curve: Curves.easeInOut),
      ),
      child: Container(
        width: widget.width,
        height: widget.height,
        decoration: BoxDecoration(
          color: context.palette.surfaceMuted,
          borderRadius: BorderRadius.circular(widget.radius),
        ),
      ),
    );
  }
}

/// Cards "fantasma" con la forma de una tarjeta de servicio. No desplaza: va
/// dentro de la lista o del scroll de la pantalla.
class SkeletonList extends StatelessWidget {
  const SkeletonList({this.count = 3, super.key});

  final int count;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        for (var i = 0; i < count; i++) ...[
          if (i > 0) const SizedBox(height: AppSpacing.sm),
          const _SkeletonCard(),
        ],
      ],
    );
  }
}

class _SkeletonCard extends StatelessWidget {
  const _SkeletonCard();

  @override
  Widget build(BuildContext context) {
    return const Card(
      child: Padding(
        padding: EdgeInsets.all(AppSpacing.md),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Skeleton(width: 90, height: 18),
                Spacer(),
                Skeleton(width: 64, height: 18),
              ],
            ),
            SizedBox(height: AppSpacing.md),
            Skeleton(width: 220),
            SizedBox(height: AppSpacing.xs),
            Skeleton(width: 180),
            SizedBox(height: AppSpacing.md),
            Skeleton(width: 140, height: 24),
          ],
        ),
      ),
    );
  }
}
