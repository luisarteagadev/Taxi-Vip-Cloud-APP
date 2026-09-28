import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

/// Jerarquía tipográfica (Inter). Equivalencias con el `TextTheme` de
/// Material que usan las pantallas:
///
/// | Nivel   | TextTheme      | Tamaño / peso |
/// |---------|----------------|---------------|
/// | H1      | headlineSmall  | 24 / 700      |
/// | H2      | titleLarge     | 20 / 600      |
/// | H3      | titleMedium    | 16 / 600      |
/// | H4      | titleSmall     | 14 / 600      |
/// | Body    | bodyLarge      | 16 / 400      |
/// | Body S  | bodyMedium     | 14 / 400      |
/// | Small   | bodySmall      | 12 / 400      |
/// | Label   | labelLarge     | 14 / 600      |
/// | Label S | labelMedium    | 12 / 500      |
/// | Caption | labelSmall     | 11 / 500      |
class AppTextStyles {
  const AppTextStyles._();

  static TextTheme textTheme({
    required Color primary,
    required Color secondary,
  }) {
    TextStyle style(
      double size,
      FontWeight weight,
      Color color, {
      double height = 1.4,
      double letterSpacing = 0,
    }) => TextStyle(
      fontSize: size,
      fontWeight: weight,
      color: color,
      height: height,
      letterSpacing: letterSpacing,
    );

    return GoogleFonts.interTextTheme(
      TextTheme(
        displaySmall: style(32, FontWeight.w700, primary, height: 1.2),
        headlineMedium: style(28, FontWeight.w700, primary, height: 1.25),
        headlineSmall: style(
          24,
          FontWeight.w700,
          primary,
          height: 1.3,
          letterSpacing: -0.2,
        ),
        titleLarge: style(20, FontWeight.w600, primary, height: 1.3),
        titleMedium: style(16, FontWeight.w600, primary),
        titleSmall: style(14, FontWeight.w600, primary),
        bodyLarge: style(16, FontWeight.w400, primary, height: 1.5),
        bodyMedium: style(14, FontWeight.w400, secondary, height: 1.45),
        bodySmall: style(12, FontWeight.w400, secondary),
        labelLarge: style(14, FontWeight.w600, primary),
        labelMedium: style(12, FontWeight.w500, secondary),
        labelSmall: style(
          11,
          FontWeight.w500,
          secondary,
          letterSpacing: 0.2,
        ),
      ),
    );
  }
}
