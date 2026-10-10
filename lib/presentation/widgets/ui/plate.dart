import 'package:flutter/material.dart';
import 'package:taxivip_driver/core/theme/app_colors.dart';
import 'package:taxivip_driver/core/theme/app_spacing.dart';
import 'package:taxivip_driver/core/theme/app_text_styles.dart';

enum PlateSize { small, large }

/// La cifra que manda en este momento (hora de recojo, monto a cobrar, placa
/// del vehículo) como una placa de rodaje: lámina blanca reflectiva, filo
/// negro por dentro y caracteres condensados. Es igual en ambos temas.
///
/// Solo una por pantalla en tamaño grande: si todo es placa, nada manda.
class Plate extends StatelessWidget {
  const Plate({
    required this.figure,
    this.caption,
    this.size = PlateSize.large,
    this.semanticsLabel,
    super.key,
  });

  /// La cifra: "14:30", "S/ 45.00", "ABC-123".
  final String figure;

  /// Rótulo en versales encima de la cifra ("RECOJO HOY", "COBRAR").
  final String? caption;
  final PlateSize size;

  /// Lo que lee el lector de pantalla; por defecto rótulo y cifra.
  final String? semanticsLabel;

  @override
  Widget build(BuildContext context) {
    final large = size == PlateSize.large;
    final textTheme = Theme.of(context).textTheme;
    final outer = large ? AppRadius.lg : AppRadius.sm;
    final inset = large ? 3.0 : 2.0;

    return Semantics(
      label: semanticsLabel ?? [?caption, figure].join(' '),
      excludeSemantics: true,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: AppColors.plate,
          borderRadius: BorderRadius.circular(outer),
        ),
        child: Padding(
          padding: EdgeInsets.all(inset),
          child: DecoratedBox(
            decoration: BoxDecoration(
              border: Border.all(
                color: AppColors.plateInk,
                width: large ? 1.5 : 1,
              ),
              borderRadius: BorderRadius.circular(outer - inset),
            ),
            child: Padding(
              padding: large
                  ? const EdgeInsets.fromLTRB(
                      AppSpacing.sm,
                      AppSpacing.xs,
                      AppSpacing.sm,
                      AppSpacing.xs,
                    )
                  : const EdgeInsets.symmetric(
                      horizontal: AppSpacing.xs - 2,
                      vertical: 3,
                    ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (caption != null) ...[
                    Text(
                      caption!.toUpperCase(),
                      maxLines: 1,
                      style: AppTextStyles.caps(
                        textTheme.labelSmall,
                      )?.copyWith(color: AppColors.plateInk, height: 1.1),
                    ),
                    SizedBox(height: large ? 3 : 1),
                  ],
                  Text(
                    figure,
                    maxLines: 1,
                    style: AppTextStyles.plate(
                      large ? 40 : 20,
                      color: AppColors.plateInk,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
