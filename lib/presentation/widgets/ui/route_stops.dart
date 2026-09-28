import 'package:flutter/material.dart';
import 'package:taxivip_driver/core/theme/app_colors.dart';
import 'package:taxivip_driver/core/theme/app_spacing.dart';

/// Origen y destino unidos por una línea vertical (como en las apps de
/// taxi). Cada parada puede llevar una línea de detalle (tiempo, km).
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

  /// Título de cada parada ("Recojo", "Destino"); se omite si es null.
  final String? origenLabel;
  final String? destinoLabel;
  final String? origenDetail;
  final String? destinoDetail;

  /// Para las tarjetas de la lista: direcciones en 1 línea y menos aire.
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return Column(
      children: [
        _Stop(
          marker: _Dot(color: colorScheme.primary),
          label: origenLabel,
          address: origen,
          detail: origenDetail,
          compact: compact,
          showConnector: true,
        ),
        _Stop(
          marker: Icon(
            Icons.location_on_rounded,
            size: 18,
            color: colorScheme.error,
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

    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(
            width: 20,
            child: Column(
              children: [
                SizedBox(height: 20, child: Center(child: marker)),
                if (showConnector)
                  Expanded(
                    child: Container(
                      width: 2,
                      margin: const EdgeInsets.symmetric(vertical: 2),
                      decoration: BoxDecoration(
                        color: palette.border,
                        borderRadius: BorderRadius.circular(1),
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
                    ? (compact ? AppSpacing.xs : AppSpacing.md)
                    : 0,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (label != null)
                    Text(label!, style: textTheme.labelMedium),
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

class _Dot extends StatelessWidget {
  const _Dot({required this.color});

  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 12,
      height: 12,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        border: Border.all(color: color, width: 3),
      ),
    );
  }
}
