import 'package:flutter/material.dart';
import 'package:taxivip_driver/core/theme/app_colors.dart';
import 'package:taxivip_driver/core/theme/app_text_styles.dart';

/// Dato de una ficha: rótulo en versales arriba, valor abajo y detalle
/// opcional. Sin ícono: el rótulo ya dice qué es.
class InfoTile extends StatelessWidget {
  const InfoTile({
    required this.label,
    required this.value,
    this.detail,
    super.key,
  });

  final String label;
  final String? value;
  final String? detail;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final palette = context.palette;
    final vacio = value == null || value!.isEmpty;

    return MergeSemantics(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label.toUpperCase(),
            style: AppTextStyles.caps(
              textTheme.labelSmall,
            )?.copyWith(color: palette.textMuted),
          ),
          const SizedBox(height: 3),
          Text(
            vacio ? '—' : value!,
            style: textTheme.bodyLarge?.copyWith(
              color: vacio ? palette.textMuted : null,
            ),
          ),
          if (detail != null)
            Text(
              detail!,
              style: textTheme.bodySmall?.copyWith(
                color: palette.textSecondary,
              ),
            ),
        ],
      ),
    );
  }
}
