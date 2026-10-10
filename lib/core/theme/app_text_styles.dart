import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

/// Jerarquía tipográfica con Barlow, la familia dibujada a partir de las
/// placas y señales viales de California (empaquetada en
/// `assets/google_fonts/`, así no depende de la señal):
///
/// - Barlow Semi Condensed para titulares, títulos y etiquetas.
/// - Barlow para el texto corrido.
/// - Barlow Condensed para las cifras de placa ([plate]).
///
/// | Nivel     | TextTheme      | Familia / tamaño / peso   |
/// |-----------|----------------|---------------------------|
/// | Acción    | headlineMedium | Semi Condensed 30 / 600   |
/// | H1        | headlineSmall  | Semi Condensed 26 / 600   |
/// | H2        | titleLarge     | Semi Condensed 22 / 600   |
/// | H3        | titleMedium    | Barlow 17 / 600           |
/// | H4        | titleSmall     | Barlow 15 / 600           |
/// | Body      | bodyLarge      | Barlow 17 / 400           |
/// | Body S    | bodyMedium     | Barlow 15 / 400           |
/// | Small     | bodySmall      | Barlow 13 / 400           |
/// | Label     | labelLarge     | Semi Condensed 15 / 600   |
/// | Label S   | labelMedium    | Semi Condensed 13 / 600   |
/// | Caption   | labelSmall     | Semi Condensed 12 / 600   |
///
/// Las etiquetas de sección van en versales con [caps].
class AppTextStyles {
  const AppTextStyles._();

  static TextTheme textTheme({
    required Color primary,
    required Color secondary,
  }) {
    TextStyle semi(
      double size,
      Color color, {
      FontWeight weight = FontWeight.w600,
      double height = 1.25,
      double letterSpacing = 0,
    }) => GoogleFonts.barlowSemiCondensed(
      fontSize: size,
      fontWeight: weight,
      color: color,
      height: height,
      letterSpacing: letterSpacing,
    );

    TextStyle body(
      double size,
      Color color, {
      FontWeight weight = FontWeight.w400,
      double height = 1.45,
    }) => GoogleFonts.barlow(
      fontSize: size,
      fontWeight: weight,
      color: color,
      height: height,
    );

    return TextTheme(
      displaySmall: semi(34, primary, height: 1.1, letterSpacing: -0.3),
      headlineMedium: semi(30, primary, height: 1.15, letterSpacing: -0.2),
      headlineSmall: semi(26, primary, height: 1.2, letterSpacing: -0.1),
      titleLarge: semi(22, primary),
      titleMedium: body(17, primary, weight: FontWeight.w600, height: 1.3),
      titleSmall: body(15, primary, weight: FontWeight.w600, height: 1.3),
      bodyLarge: body(17, primary),
      bodyMedium: body(15, secondary, height: 1.4),
      bodySmall: body(13, secondary, height: 1.35),
      labelLarge: semi(15, primary, letterSpacing: 0.2),
      labelMedium: semi(13, secondary, letterSpacing: 0.6),
      labelSmall: semi(12, secondary, letterSpacing: 0.8),
    );
  }

  /// Etiqueta en versales espaciadas ("RECOJO", "PAGO"), sobre
  /// `labelMedium`/`labelSmall`.
  static TextStyle? caps(TextStyle? base) =>
      base?.copyWith(letterSpacing: 1.1, fontWeight: FontWeight.w600);

  /// Cifra de placa: Barlow Condensed con cifras tabulares, para la hora, el
  /// monto o la placa del vehículo.
  static TextStyle plate(double size, {required Color color}) =>
      GoogleFonts.barlowCondensed(
        fontSize: size,
        fontWeight: FontWeight.w600,
        color: color,
        height: 1,
        letterSpacing: size * 0.02,
        fontFeatures: const [FontFeature.tabularFigures()],
      );
}
