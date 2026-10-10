import 'package:flutter/material.dart';
import 'package:taxivip_driver/core/theme/app_colors.dart';
import 'package:taxivip_driver/core/theme/app_spacing.dart';
import 'package:taxivip_driver/core/theme/app_text_styles.dart';

/// Representación visual de `servicios.estado`. Solo cambia cómo se ve: los
/// valores internos (`confirmado`, `en_camino`, …) no se tocan.
class ServiceStatus {
  const ServiceStatus._(this.label, this._color, {this.enMarcha = false});

  final String label;
  final Color Function(BuildContext) _color;

  /// El conductor está ejecutándolo ahora: se marca como mini placa.
  final bool enMarcha;

  Color color(BuildContext context) => _color(context);

  static Color _texto(BuildContext c) => Theme.of(c).colorScheme.onSurface;

  static final Map<String, ServiceStatus> _byEstado = {
    'pendiente_cotizacion': ServiceStatus._(
      'Pendiente de cotización',
      (c) => c.palette.textMuted,
    ),
    'cotizado': ServiceStatus._('Cotizado', (c) => c.palette.textSecondary),
    'confirmado': ServiceStatus._(
      'Confirmado',
      (c) => c.palette.textSecondary,
    ),
    'asignado': ServiceStatus._('Asignado', (c) => c.palette.textSecondary),
    'en_camino': const ServiceStatus._(
      'En camino al recojo',
      _texto,
      enMarcha: true,
    ),
    'llego': const ServiceStatus._('En el recojo', _texto, enMarcha: true),
    'en_curso': const ServiceStatus._('En viaje', _texto, enMarcha: true),
    'finalizado': ServiceStatus._('Finalizado', (c) => c.palette.success),
    'cancelado': ServiceStatus._(
      'Cancelado por la central',
      (c) => Theme.of(c).colorScheme.error,
    ),
  };

  /// Estilo del estado; uno neutro con el valor tal cual si es desconocido.
  // ignore: prefer_constructors_over_static_methods
  static ServiceStatus of(String estado) =>
      _byEstado[estado] ?? ServiceStatus._(estado, (c) => c.palette.textMuted);
}

/// Estado de un servicio: en versales con su marca de color o, si está en
/// marcha, como mini placa.
class StatusBadge extends StatelessWidget {
  const StatusBadge({required this.estado, super.key});

  final String estado;

  @override
  Widget build(BuildContext context) {
    final status = ServiceStatus.of(estado);
    return AppBadge(
      label: status.label,
      color: status.color(context),
      filled: status.enMarcha,
    );
  }
}

/// Tipo de servicio (`servicios.tipo_servicio`), en texto discreto.
class ServiceTypeBadge extends StatelessWidget {
  const ServiceTypeBadge({required this.tipo, super.key});

  final String tipo;

  static const Map<String, (String, IconData?)> _labels = {
    'punto_a_punto': ('Punto a punto', null),
    'hacia_aeropuerto': ('Hacia aeropuerto', Icons.flight_takeoff_rounded),
    'desde_aeropuerto': ('Desde aeropuerto', Icons.flight_land_rounded),
  };

  @override
  Widget build(BuildContext context) {
    final (label, icon) = _labels[tipo] ?? (tipo.replaceAll('_', ' '), null);
    return AppBadge(
      label: label,
      icon: icon,
      color: context.palette.textSecondary,
    );
  }
}

/// Rótulo en versales con una marca cuadrada (o un ícono) del color, sin
/// fondo; [filled] lo convierte en una mini placa (lámina y tinta).
class AppBadge extends StatelessWidget {
  const AppBadge({
    required this.label,
    required this.color,
    this.icon,
    this.filled = false,
    super.key,
  });

  final String label;
  final Color color;
  final IconData? icon;
  final bool filled;

  @override
  Widget build(BuildContext context) {
    final base = AppTextStyles.caps(Theme.of(context).textTheme.labelSmall);
    final text = Text(
      label.toUpperCase(),
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      style: base?.copyWith(color: filled ? AppColors.plateInk : color),
    );

    if (filled) {
      return DecoratedBox(
        decoration: const BoxDecoration(
          color: AppColors.plate,
          borderRadius: AppRadius.smAll,
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
          child: text,
        ),
      );
    }

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (icon != null)
          Icon(icon, size: 15, color: color)
        else
          ColoredBox(
            color: color,
            child: const SizedBox.square(dimension: 7),
          ),
        const SizedBox(width: AppSpacing.xxs + 2),
        Flexible(child: text),
      ],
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
