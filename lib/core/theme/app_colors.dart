import 'package:flutter/material.dart';

/// Tokens de color de la app: "placa y asfalto". Un fondo de asfalto grafito
/// donde casi todo calla, y la lámina blanca reflectiva de la placa de rodaje
/// (con su tinta negra) solo para lo que manda: la cifra del momento y la
/// acción principal. El ámbar se reserva para lo pendiente (por cobrar,
/// avisos de la central).
///
/// En las pantallas no se usan directamente: se leen del tema con
/// `Theme.of(context).colorScheme` o `context.palette` (ver [AppPalette]),
/// así el modo claro funciona solo.
class AppColors {
  const AppColors._();

  // Placa (igual en ambos modos: es un objeto, no una superficie).
  static const Color plate = Color(0xFFF2F3EE);
  static const Color plateInk = Color(0xFF0D0D0D);

  // Modo oscuro (el de por defecto)
  static const Color asphalt = Color(0xFF15171A);
  static const Color asphaltRaised = Color(0xFF1D2024);
  static const Color asphaltMuted = Color(0xFF262A2F);
  static const Color seamDark = Color(0xFF30343A);
  static const Color textPrimaryDark = Color(0xFFECEDE8);
  static const Color textSecondaryDark = Color(0xFFA9ADA6);
  static const Color textMutedDark = Color(0xFF878B84);
  static const Color amberDark = Color(0xFFF2B233);
  static const Color successDark = Color(0xFF4CC38A);
  static const Color errorDark = Color(0xFFEF5B57);
  static const Color infoDark = Color(0xFF8FB3E8);

  // Modo claro (concreto, no crema)
  static const Color concrete = Color(0xFFE8EAE6);
  static const Color concreteRaised = Color(0xFFF6F7F4);
  static const Color concreteMuted = Color(0xFFDDE0DB);
  static const Color seamLight = Color(0xFFC9CDC6);
  static const Color textPrimary = Color(0xFF15171A);
  static const Color textSecondary = Color(0xFF484C47);
  static const Color textMuted = Color(0xFF62665F);
  static const Color amber = Color(0xFF8F6200);
  static const Color success = Color(0xFF1D7A4E);
  static const Color error = Color(0xFFC8332F);
  static const Color info = Color(0xFF2F5E9E);

  /// Trazo de la ruta: ámbar sobre el mapa oscuro, asfalto sobre el claro.
  static const Color rutaDark = amberDark;
  static const Color rutaLight = Color(0xFF15171A);
}

/// Colores semánticos que Material no trae en `ColorScheme`. Uno por modo.
@immutable
class AppPalette extends ThemeExtension<AppPalette> {
  const AppPalette({
    required this.success,
    required this.warning,
    required this.info,
    required this.textSecondary,
    required this.textMuted,
    required this.border,
    required this.surfaceMuted,
    required this.ruta,
  });

  static const dark = AppPalette(
    success: AppColors.successDark,
    warning: AppColors.amberDark,
    info: AppColors.infoDark,
    textSecondary: AppColors.textSecondaryDark,
    textMuted: AppColors.textMutedDark,
    border: AppColors.seamDark,
    surfaceMuted: AppColors.asphaltMuted,
    ruta: AppColors.rutaDark,
  );

  static const light = AppPalette(
    success: AppColors.success,
    warning: AppColors.amber,
    info: AppColors.info,
    textSecondary: AppColors.textSecondary,
    textMuted: AppColors.textMuted,
    border: AppColors.seamLight,
    surfaceMuted: AppColors.concreteMuted,
    ruta: AppColors.rutaLight,
  );

  final Color success;

  /// Ámbar de lo pendiente: por cobrar, indicaciones y avisos.
  final Color warning;
  final Color info;
  final Color textSecondary;
  final Color textMuted;

  /// Costura de 1 px que separa secciones (no hay cajas con borde).
  final Color border;

  /// Fondo de skeletons, avatares y bloques pulsados.
  final Color surfaceMuted;

  /// Trazo de la ruta en el mapa.
  final Color ruta;

  Color get plate => AppColors.plate;
  Color get plateInk => AppColors.plateInk;

  @override
  AppPalette copyWith({
    Color? success,
    Color? warning,
    Color? info,
    Color? textSecondary,
    Color? textMuted,
    Color? border,
    Color? surfaceMuted,
    Color? ruta,
  }) => AppPalette(
    success: success ?? this.success,
    warning: warning ?? this.warning,
    info: info ?? this.info,
    textSecondary: textSecondary ?? this.textSecondary,
    textMuted: textMuted ?? this.textMuted,
    border: border ?? this.border,
    surfaceMuted: surfaceMuted ?? this.surfaceMuted,
    ruta: ruta ?? this.ruta,
  );

  @override
  AppPalette lerp(AppPalette? other, double t) {
    if (other == null) return this;
    return AppPalette(
      success: Color.lerp(success, other.success, t)!,
      warning: Color.lerp(warning, other.warning, t)!,
      info: Color.lerp(info, other.info, t)!,
      textSecondary: Color.lerp(textSecondary, other.textSecondary, t)!,
      textMuted: Color.lerp(textMuted, other.textMuted, t)!,
      border: Color.lerp(border, other.border, t)!,
      surfaceMuted: Color.lerp(surfaceMuted, other.surfaceMuted, t)!,
      ruta: Color.lerp(ruta, other.ruta, t)!,
    );
  }
}

extension AppPaletteContext on BuildContext {
  /// Colores semánticos del tema actual (oscuro o claro).
  AppPalette get palette => Theme.of(this).extension<AppPalette>()!;
}
