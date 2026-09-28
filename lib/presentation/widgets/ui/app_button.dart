import 'package:flutter/material.dart';
import 'package:taxivip_driver/core/theme/app_spacing.dart';

enum _Variant { primary, secondary }

/// Botón de ancho completo con estado de carga: mientras [loading] es true
/// muestra un spinner en lugar del texto y no se puede tocar.
class AppButton extends StatelessWidget {
  const AppButton.primary({
    required this.label,
    required this.onPressed,
    this.icon,
    this.loading = false,
    super.key,
  }) : _variant = _Variant.primary;

  const AppButton.secondary({
    required this.label,
    required this.onPressed,
    this.icon,
    this.loading = false,
    super.key,
  }) : _variant = _Variant.secondary;

  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;
  final bool loading;
  final _Variant _variant;

  @override
  Widget build(BuildContext context) {
    final primary = _variant == _Variant.primary;
    final spinnerColor = primary
        ? Theme.of(context).colorScheme.onPrimary
        : Theme.of(context).colorScheme.primary;

    final child = AnimatedSwitcher(
      duration: AppDurations.fast,
      child: loading
          ? SizedBox.square(
              key: const ValueKey('loading'),
              dimension: 20,
              child: CircularProgressIndicator(
                strokeWidth: 2.2,
                color: spinnerColor,
              ),
            )
          : Row(
              key: const ValueKey('label'),
              mainAxisSize: MainAxisSize.min,
              children: [
                if (icon != null) ...[
                  Icon(icon, size: 20),
                  const SizedBox(width: AppSpacing.xs),
                ],
                Flexible(child: Text(label, overflow: TextOverflow.ellipsis)),
              ],
            ),
    );

    final onTap = loading ? null : onPressed;
    return primary
        ? FilledButton(
            onPressed: onTap,
            // Mientras carga conserva su color (no el gris de deshabilitado).
            style: loading
                ? FilledButton.styleFrom(
                    disabledBackgroundColor: Theme.of(
                      context,
                    ).colorScheme.primary.withValues(alpha: 0.85),
                  )
                : null,
            child: child,
          )
        : OutlinedButton(onPressed: onTap, child: child);
  }
}
