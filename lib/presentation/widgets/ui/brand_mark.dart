import 'package:flutter/material.dart';
import 'package:taxivip_driver/core/theme/app_spacing.dart';

/// Logo de la app: icono en un contenedor de marca + nombre.
class BrandMark extends StatelessWidget {
  const BrandMark({this.subtitle, super.key});

  final String? subtitle;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 64,
          height: 64,
          decoration: BoxDecoration(
            color: colorScheme.primary,
            borderRadius: AppRadius.lgAll,
          ),
          child: Icon(
            Icons.local_taxi_rounded,
            size: 34,
            color: colorScheme.onPrimary,
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        Text('TaxiVip Driver', style: textTheme.headlineSmall),
        if (subtitle != null) ...[
          const SizedBox(height: AppSpacing.xxs),
          Text(
            subtitle!,
            textAlign: TextAlign.center,
            style: textTheme.bodyMedium,
          ),
        ],
      ],
    );
  }
}
