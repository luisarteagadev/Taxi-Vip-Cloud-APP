import 'package:flutter/material.dart';

/// Tokens de color de la app. La marca (primary / secondary) viene del Panel
/// de Control de Taxi VIP Perú; el resto es una escala neutra tipo SaaS.
///
/// En las pantallas no se usan directamente: se leen del tema con
/// `Theme.of(context).colorScheme` o `context.palette` (ver [AppPalette]),
/// así el modo oscuro funciona solo.
class AppColors {
  const AppColors._();

  // Marca
  static const Color primary = Color(0xFF1F5BAE);
  static const Color primaryDark = Color(0xFF7FA8E6); // primary en modo oscuro
  static const Color secondary = Color(0xFF138A80);
  static const Color secondaryDark = Color(0xFF5CC4B8);

  // Estados
  static const Color success = Color(0xFF12B76A);
  static const Color warning = Color(0xFFF79009);
  static const Color error = Color(0xFFD92D20);
  static const Color info = Color(0xFF2E90FA);

  // Modo claro
  static const Color background = Color(0xFFF6F7F9);
  static const Color surface = Color(0xFFFFFFFF);
  static const Color surfaceMuted = Color(0xFFF2F4F7);
  static const Color border = Color(0xFFE4E7EC);
  static const Color textPrimary = Color(0xFF101828);
  static const Color textSecondary = Color(0xFF475467);
  static const Color textMuted = Color(0xFF98A2B3);

  // Modo oscuro
  static const Color backgroundDark = Color(0xFF0C111D);
  static const Color surfaceDark = Color(0xFF161B26);
  static const Color surfaceMutedDark = Color(0xFF1F242F);
  static const Color borderDark = Color(0xFF2C3340);
  static const Color textPrimaryDark = Color(0xFFF5F5F6);
  static const Color textSecondaryDark = Color(0xFFCECFD2);
  static const Color textMutedDark = Color(0xFF85888E);
}

/// Colores semánticos que Material no trae en `ColorScheme` (éxito, aviso,
/// info, texto apagado, borde, superficie atenuada). Uno por modo.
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
  });

  static const light = AppPalette(
    success: AppColors.success,
    warning: AppColors.warning,
    info: AppColors.info,
    textSecondary: AppColors.textSecondary,
    textMuted: AppColors.textMuted,
    border: AppColors.border,
    surfaceMuted: AppColors.surfaceMuted,
  );

  static const dark = AppPalette(
    success: Color(0xFF47CD89),
    warning: Color(0xFFFDB022),
    info: Color(0xFF53B1FD),
    textSecondary: AppColors.textSecondaryDark,
    textMuted: AppColors.textMutedDark,
    border: AppColors.borderDark,
    surfaceMuted: AppColors.surfaceMutedDark,
  );

  final Color success;
  final Color warning;
  final Color info;
  final Color textSecondary;
  final Color textMuted;
  final Color border;

  /// Fondo de chips, skeletons y bloques secundarios dentro de una card.
  final Color surfaceMuted;

  @override
  AppPalette copyWith({
    Color? success,
    Color? warning,
    Color? info,
    Color? textSecondary,
    Color? textMuted,
    Color? border,
    Color? surfaceMuted,
  }) => AppPalette(
    success: success ?? this.success,
    warning: warning ?? this.warning,
    info: info ?? this.info,
    textSecondary: textSecondary ?? this.textSecondary,
    textMuted: textMuted ?? this.textMuted,
    border: border ?? this.border,
    surfaceMuted: surfaceMuted ?? this.surfaceMuted,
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
    );
  }
}

extension AppPaletteContext on BuildContext {
  /// Colores semánticos del tema actual (claro u oscuro).
  AppPalette get palette => Theme.of(this).extension<AppPalette>()!;
}
