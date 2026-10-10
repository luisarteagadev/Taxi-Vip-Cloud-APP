import 'package:flutter/material.dart';
import 'package:taxivip_driver/core/theme/app_colors.dart';
import 'package:taxivip_driver/core/theme/app_spacing.dart';
import 'package:taxivip_driver/core/theme/app_text_styles.dart';
import 'package:taxivip_driver/presentation/widgets/ui/plate.dart';

/// El nombre de la app como placa: "TAXI VIP", y debajo para quién es.
class BrandMark extends StatelessWidget {
  const BrandMark({this.subtitle, super.key});

  final String? subtitle;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Semantics(
      label: 'TaxiVip Driver',
      excludeSemantics: subtitle == null,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Plate(
            caption: 'Perú',
            figure: 'TAXI VIP',
            semanticsLabel: 'TaxiVip Driver',
          ),
          const SizedBox(height: AppSpacing.sm),
          Text(
            'CONDUCTOR',
            style: AppTextStyles.caps(
              textTheme.labelMedium,
            )?.copyWith(color: context.palette.textSecondary, letterSpacing: 3),
          ),
          if (subtitle != null) ...[
            const SizedBox(height: AppSpacing.xs),
            Text(
              subtitle!,
              textAlign: TextAlign.center,
              style: textTheme.bodyMedium,
            ),
          ],
        ],
      ),
    );
  }
}
