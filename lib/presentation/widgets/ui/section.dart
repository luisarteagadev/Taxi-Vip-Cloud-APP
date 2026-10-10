import 'package:flutter/material.dart';
import 'package:taxivip_driver/core/theme/app_colors.dart';
import 'package:taxivip_driver/core/theme/app_spacing.dart';
import 'package:taxivip_driver/core/theme/app_text_styles.dart';

/// Bloque de una pantalla separado por una costura de 1 px arriba, con su
/// rótulo en versales: la estructura va con filetes, no con cajas.
class Section extends StatelessWidget {
  const Section({
    required this.children,
    this.title,
    this.trailing,
    this.spacing = AppSpacing.md,
    this.ruled = true,
    super.key,
  });

  final String? title;

  /// Junto al rótulo (p. ej. el tipo de servicio).
  final Widget? trailing;
  final List<Widget> children;

  /// Separación vertical entre [children].
  final double spacing;

  /// false para el primer bloque, pegado a la cabecera.
  final bool ruled;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        border: ruled
            ? Border(top: BorderSide(color: context.palette.border))
            : null,
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: AppSpacing.lg),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (title != null) ...[
              SectionHeader(title: title!, trailing: trailing),
            ],
            for (var i = 0; i < children.length; i++) ...[
              if (i > 0) SizedBox(height: spacing),
              children[i],
            ],
          ],
        ),
      ),
    );
  }
}

/// Rótulo de un bloque en versales ("RECORRIDO", "PAGO"), con algo opcional
/// a la derecha.
class SectionHeader extends StatelessWidget {
  const SectionHeader({required this.title, this.trailing, super.key});

  final String title;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final style = AppTextStyles.caps(
      Theme.of(context).textTheme.labelMedium,
    )?.copyWith(color: context.palette.textSecondary);

    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.sm),
      child: Semantics(
        header: true,
        child: Row(
          children: [
            Expanded(child: Text(title.toUpperCase(), style: style)),
            ?trailing,
          ],
        ),
      ),
    );
  }
}
