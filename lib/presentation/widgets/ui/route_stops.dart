import 'package:flutter/material.dart';
import 'package:taxivip_driver/core/theme/app_colors.dart';
import 'package:taxivip_driver/core/theme/app_spacing.dart';
import 'package:taxivip_driver/core/theme/app_text_styles.dart';

/// Recojo y destino unidos por una línea vertical: anillo para el recojo,
/// cuadro lleno para el destino. Cada parada puede llevar una línea de
/// detalle (tiempo, km).
class RouteStops extends StatelessWidget {
  const RouteStops({
    required this.origen,
    required this.destino,
    this.origenLabel,
    this.destinoLabel,
    this.origenDetail,
    this.destinoDetail,
    this.compact = false,
    super.key,
  });

  final String? origen;
  final String? destino;

  /// Rótulo de cada parada ("Recojo", "Destino"); se omite si es null.
  final String? origenLabel;
  final String? destinoLabel;
  final String? origenDetail;
  final String? destinoDetail;

  /// Para las filas de la lista: direcciones en 1 línea y menos aire.
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final color = Theme.of(context).colorScheme.onSurface;
    return Column(
      children: [
        _Stop(
          marker: Container(
            width: 10,
            height: 10,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(color: color, width: 2),
            ),
          ),
          label: origenLabel,
          address: origen,
          detail: origenDetail,
          compact: compact,
          showConnector: true,
        ),
        _Stop(
          marker: ColoredBox(
            color: color,
            child: const SizedBox.square(dimension: 10),
          ),
          label: destinoLabel,
          address: destino,
          detail: destinoDetail,
          compact: compact,
          showConnector: false,
        ),
      ],
    );
  }
}

class _Stop extends StatelessWidget {
  const _Stop({
    required this.marker,
    required this.label,
    required this.address,
    required this.detail,
    required this.compact,
    required this.showConnector,
  });

  final Widget marker;
  final String? label;
  final String? address;
  final String? detail;
  final bool compact;
  final bool showConnector;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final palette = context.palette;
    final text = address == null || address!.isEmpty ? '—' : address!;
    // El marcador se centra en la primera línea de la dirección.
    final markerBox = label == null ? (compact ? 21.0 : 24.0) : 18.0;

    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(
            width: 16,
            child: Column(
              children: [
                SizedBox(
                  height: markerBox,
                  child: Center(child: marker),
                ),
                if (showConnector)
                  Expanded(
                    child: Center(
                      child: Container(
                        width: 1.5,
                        margin: const EdgeInsets.symmetric(vertical: 2),
                        color: palette.textMuted,
                      ),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Padding(
              padding: EdgeInsets.only(
                bottom: showConnector
                    ? (compact ? AppSpacing.xxs : AppSpacing.md)
                    : 0,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (label != null)
                    SizedBox(
                      height: markerBox,
                      child: Align(
                        alignment: Alignment.centerLeft,
                        child: Text(
                          label!.toUpperCase(),
                          style: AppTextStyles.caps(
                            textTheme.labelSmall,
                          )?.copyWith(color: palette.textMuted),
                        ),
                      ),
                    ),
                  Text(
                    text,
                    maxLines: compact ? 1 : 3,
                    overflow: TextOverflow.ellipsis,
                    style: compact
                        ? textTheme.bodyMedium?.copyWith(
                            color: Theme.of(context).colorScheme.onSurface,
                          )
                        : textTheme.bodyLarge,
                  ),
                  if (detail != null)
                    Padding(
                      padding: const EdgeInsets.only(top: 2),
                      child: Text(
                        detail!,
                        style: textTheme.bodySmall?.copyWith(
                          color: palette.textSecondary,
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
