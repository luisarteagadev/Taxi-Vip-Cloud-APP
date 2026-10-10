import 'package:flutter/material.dart';
import 'package:taxivip_driver/core/theme/app_colors.dart';
import 'package:taxivip_driver/core/theme/app_spacing.dart';

enum _Variant { primary, secondary }

/// Botón de ancho completo con estado de carga: mientras [loading] es true
/// muestra un spinner en lugar del texto y no se puede tocar.
///
/// El principal es una lámina de placa (blanca, filo negro, versales) de
/// 56 dp: se encuentra y se toca de reojo, de día y de noche. El secundario
/// es un contorno sobrio.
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

  static const double height = 56;

  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;
  final bool loading;
  final _Variant _variant;

  @override
  Widget build(BuildContext context) {
    return _variant == _Variant.primary
        ? _primary(context)
        : _secondary(context);
  }

  Widget _content({
    required Color color,
    required TextStyle? style,
    required String text,
  }) {
    if (loading) {
      return SizedBox.square(
        dimension: 22,
        child: CircularProgressIndicator(
          // Si no, el lector de pantalla no anuncia nada al cargar.
          semanticsLabel: '$label, procesando',
          strokeWidth: 2.4,
          color: color,
        ),
      );
    }
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (icon != null) ...[
          Icon(icon, size: 22, color: color),
          const SizedBox(width: AppSpacing.xs),
        ],
        Flexible(
          child: Text(
            text,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: style?.copyWith(color: color),
          ),
        ),
      ],
    );
  }

  Widget _primary(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final onTap = loading ? null : onPressed;
    // Mientras carga conserva la lámina (no el gris de deshabilitado).
    final enabled = onTap != null || loading;
    final ink = enabled
        ? AppColors.plateInk
        : AppColors.plateInk.withValues(alpha: 0.45);

    return Semantics(
      button: true,
      enabled: onTap != null,
      child: Material(
        color: enabled
            ? AppColors.plate
            : AppColors.plate.withValues(alpha: 0.4),
        borderRadius: AppRadius.mdAll,
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          splashColor: AppColors.plateInk.withValues(alpha: 0.12),
          highlightColor: AppColors.plateInk.withValues(alpha: 0.08),
          child: Padding(
            padding: const EdgeInsets.all(3),
            child: DecoratedBox(
              decoration: BoxDecoration(
                border: Border.all(color: ink, width: 1.5),
                borderRadius: BorderRadius.circular(AppRadius.md - 2),
              ),
              child: SizedBox(
                height: height - 6,
                child: Center(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.md,
                    ),
                    child: _content(
                      color: ink,
                      text: label.toUpperCase(),
                      style: textTheme.labelLarge?.copyWith(
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 1,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _secondary(BuildContext context) {
    final theme = Theme.of(context);
    final color = onPressed == null && !loading
        ? context.palette.textMuted
        : theme.colorScheme.onSurface;

    return OutlinedButton(
      onPressed: loading ? null : onPressed,
      style: OutlinedButton.styleFrom(
        minimumSize: const Size.fromHeight(height),
      ),
      child: _content(
        color: color,
        text: label,
        style: theme.textTheme.labelLarge?.copyWith(fontSize: 17),
      ),
    );
  }
}
