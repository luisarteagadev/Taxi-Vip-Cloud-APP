import 'package:flutter/material.dart';

/// Escala de espaciado (múltiplos de 4). Usar estos valores en paddings y
/// separaciones en vez de números sueltos.
class AppSpacing {
  const AppSpacing._();

  static const double xxs = 4;
  static const double xs = 8;
  static const double sm = 12;
  static const double md = 16;
  static const double lg = 20;
  static const double xl = 24;
  static const double xxl = 32;

  /// Margen lateral de las pantallas.
  static const EdgeInsets page = EdgeInsets.all(md);
}

/// Radios de borde.
class AppRadius {
  const AppRadius._();

  /// Placas pequeñas, chips y badges.
  static const double sm = 4;

  /// Botones (láminas), inputs, snackbars.
  static const double md = 6;

  /// Mapas y placas grandes.
  static const double lg = 8;

  /// Hojas inferiores y diálogos.
  static const double xl = 14;

  static const BorderRadius smAll = BorderRadius.all(Radius.circular(sm));
  static const BorderRadius mdAll = BorderRadius.all(Radius.circular(md));
  static const BorderRadius lgAll = BorderRadius.all(Radius.circular(lg));
  static const BorderRadius xlAll = BorderRadius.all(Radius.circular(xl));
}

/// Sombras: solo para elementos que flotan (sobre el mapa, barra inferior).
class AppShadows {
  const AppShadows._();

  static const List<BoxShadow> floating = [
    BoxShadow(color: Color(0x33000000), blurRadius: 16, offset: Offset(0, 4)),
    BoxShadow(color: Color(0x1F000000), blurRadius: 4, offset: Offset(0, 1)),
  ];
}

/// Duraciones de las microinteracciones (rápidas y discretas).
class AppDurations {
  const AppDurations._();

  static const Duration fast = Duration(milliseconds: 150);
  static const Duration normal = Duration(milliseconds: 250);
}
