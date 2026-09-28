import 'package:flutter/material.dart';
import 'package:taxivip_driver/core/theme/app_colors.dart';
import 'package:taxivip_driver/core/theme/app_spacing.dart';

/// Representación visual de `servicios.estado`. Solo cambia cómo se ve: los
/// valores internos (`confirmado`, `en_camino`, …) no se tocan.
class ServiceStatus {
  const ServiceStatus._(this.label, this.icon, this._color);

  final String label;
  final IconData icon;
  final Color Function(BuildContext) _color;

  Color color(BuildContext context) => _color(context);

  static final Map<String, ServiceStatus> _byEstado = {
    'pendiente_cotizacion': ServiceStatus._(
      'Pendiente de cotización',
      Icons.hourglass_empty_rounded,
      (c) => c.palette.textMuted,
    ),
    'cotizado': ServiceStatus._(
      'Cotizado',
      Icons.request_quote_outlined,
      (c) => c.palette.info,
    ),
    'confirmado': ServiceStatus._(
      'Confirmado',
      Icons.check_circle_outline_rounded,
      (c) => c.palette.info,
    ),
    'asignado': ServiceStatus._(
      'Asignado',
      Icons.assignment_ind_outlined,
      (c) => Theme.of(c).colorScheme.primary,
    ),
    'en_camino': ServiceStatus._(
      'En camino al recojo',
      Icons.directions_car_filled_outlined,
      (c) => c.palette.warning,
    ),
    'llego': ServiceStatus._(
      'En el punto de recojo',
      Icons.place_outlined,
      (c) => Theme.of(c).colorScheme.secondary,
    ),
    'en_curso': ServiceStatus._(
      'En viaje',
      Icons.route_outlined,
      (c) => Theme.of(c).colorScheme.primary,
    ),
    'finalizado': ServiceStatus._(
      'Finalizado',
      Icons.flag_outlined,
      (c) => c.palette.success,
    ),
    'cancelado': ServiceStatus._(
      'Cancelado por la central',
      Icons.cancel_outlined,
      (c) => Theme.of(c).colorScheme.error,
    ),
  };

  /// Estilo del estado; uno neutro con el valor tal cual si es desconocido.
  // ignore: prefer_constructors_over_static_methods
  static ServiceStatus of(String estado) =>
      _byEstado[estado] ??
      ServiceStatus._(
        estado,
        Icons.help_outline_rounded,
        (c) => c.palette.textMuted,
      );
}

/// Etiqueta de color para un estado de servicio.
class StatusBadge extends StatelessWidget {
  const StatusBadge({required this.estado, super.key});

  final String estado;

  @override
  Widget build(BuildContext context) {
    final status = ServiceStatus.of(estado);
    return AppBadge(
      label: status.label,
      icon: status.icon,
      color: status.color(context),
    );
  }
}

/// Tipo de servicio (`servicios.tipo_servicio`) con icono.
class ServiceTypeBadge extends StatelessWidget {
  const ServiceTypeBadge({required this.tipo, super.key});

  final String tipo;

  static const Map<String, (String, IconData)> _labels = {
    'punto_a_punto': ('Punto a punto', Icons.swap_calls_rounded),
    'hacia_aeropuerto': ('Hacia aeropuerto', Icons.flight_takeoff_rounded),
    'desde_aeropuerto': ('Desde aeropuerto', Icons.flight_land_rounded),
  };

  @override
  Widget build(BuildContext context) {
    final (label, icon) =
        _labels[tipo] ??
        (tipo.replaceAll('_', ' '), Icons.local_taxi_outlined);
    return AppBadge(
      label: label,
      icon: icon,
      color: context.palette.textSecondary,
      subtle: true,
    );
  }
}

/// Badge base: fondo tenue del color + texto e icono del color.
class AppBadge extends StatelessWidget {
  const AppBadge({
    required this.label,
    required this.color,
    this.icon,
    this.subtle = false,
    super.key,
  });

  final String label;
  final Color color;
  final IconData? icon;

  /// Fondo gris neutro en vez del color (para datos secundarios).
  final bool subtle;

  @override
  Widget build(BuildContext context) {
    final background = subtle
        ? context.palette.surfaceMuted
        : color.withValues(alpha: 0.12);
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.xs,
        vertical: AppSpacing.xxs,
      ),
      decoration: BoxDecoration(
        color: background,
        borderRadius: AppRadius.smAll,
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 14, color: color),
            const SizedBox(width: AppSpacing.xxs),
          ],
          Flexible(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: Theme.of(context).textTheme.labelMedium?.copyWith(
                color: color,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Medio de pago (`pagos.medio_pago`) en texto para el conductor.
String medioPagoLabel(String medio) => switch (medio) {
  'efectivo' => 'Efectivo',
  'yape' || 'plin' => 'Yape / Plin',
  'tarjeta' => 'Tarjeta',
  'credito_corporativo' => 'Crédito corporativo',
  _ => medio,
};
