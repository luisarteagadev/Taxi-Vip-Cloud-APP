import 'package:flutter/material.dart';
import 'package:taxivip_driver/core/theme/app_colors.dart';
import 'package:taxivip_driver/core/theme/app_spacing.dart';
import 'package:taxivip_driver/core/theme/app_text_styles.dart';

/// Tema Material 3 de la app: todos los componentes (botones, inputs, hojas,
/// diálogos, menú lateral…) toman sus medidas y colores de los tokens de
/// `app_colors.dart` y `app_spacing.dart`. El oscuro es el de por defecto
/// (ver `themeModeProvider`).
class AppTheme {
  const AppTheme._();

  static ThemeData get dark => _build(
    brightness: Brightness.dark,
    primary: AppColors.plate,
    onPrimary: AppColors.plateInk,
    secondary: AppColors.amberDark,
    error: AppColors.errorDark,
    background: AppColors.asphalt,
    surface: AppColors.asphaltRaised,
    textPrimary: AppColors.textPrimaryDark,
    textSecondary: AppColors.textSecondaryDark,
    palette: AppPalette.dark,
  );

  static ThemeData get light => _build(
    brightness: Brightness.light,
    primary: AppColors.textPrimary,
    onPrimary: AppColors.concreteRaised,
    secondary: AppColors.amber,
    error: AppColors.error,
    background: AppColors.concrete,
    surface: AppColors.concreteRaised,
    textPrimary: AppColors.textPrimary,
    textSecondary: AppColors.textSecondary,
    palette: AppPalette.light,
  );

  static ThemeData _build({
    required Brightness brightness,
    required Color primary,
    required Color onPrimary,
    required Color secondary,
    required Color error,
    required Color background,
    required Color surface,
    required Color textPrimary,
    required Color textSecondary,
    required AppPalette palette,
  }) {
    final isDark = brightness == Brightness.dark;
    // Los bordes de controles (inputs, botones secundarios, chips) necesitan
    // 3:1 contra el fondo: la costura de las secciones no alcanza.
    final controlBorder = palette.textMuted;
    final colorScheme = ColorScheme(
      brightness: brightness,
      primary: primary,
      onPrimary: onPrimary,
      primaryContainer: palette.surfaceMuted,
      onPrimaryContainer: textPrimary,
      secondary: secondary,
      onSecondary: AppColors.plateInk,
      secondaryContainer: palette.surfaceMuted,
      onSecondaryContainer: textPrimary,
      error: error,
      onError: isDark ? AppColors.plateInk : Colors.white,
      surface: surface,
      onSurface: textPrimary,
      onSurfaceVariant: textSecondary,
      outline: controlBorder,
      outlineVariant: palette.border,
      surfaceContainerLowest: background,
      surfaceContainerLow: surface,
      surfaceContainer: surface,
      surfaceContainerHigh: palette.surfaceMuted,
      surfaceContainerHighest: palette.surfaceMuted,
      inverseSurface: isDark ? AppColors.plate : AppColors.asphalt,
      onInverseSurface: isDark ? AppColors.plateInk : AppColors.textPrimaryDark,
      surfaceTint: Colors.transparent,
      shadow: Colors.black,
      scrim: Colors.black,
    );
    final textTheme = AppTextStyles.textTheme(
      primary: textPrimary,
      secondary: textSecondary,
    );

    const buttonSize = Size.fromHeight(52);
    const buttonShape = RoundedRectangleBorder(borderRadius: AppRadius.mdAll);
    final buttonText = textTheme.labelLarge?.copyWith(fontSize: 16);

    OutlineInputBorder inputBorder(Color color, [double width = 1]) =>
        OutlineInputBorder(
          borderRadius: AppRadius.mdAll,
          borderSide: BorderSide(color: color, width: width),
        );

    return ThemeData(
      useMaterial3: true,
      brightness: brightness,
      colorScheme: colorScheme,
      scaffoldBackgroundColor: background,
      canvasColor: background,
      textTheme: textTheme,
      extensions: [palette],
      splashFactory: InkRipple.splashFactory,
      visualDensity: VisualDensity.standard,
      pageTransitionsTheme: const PageTransitionsTheme(
        builders: {
          TargetPlatform.android: FadeForwardsPageTransitionsBuilder(),
          TargetPlatform.iOS: CupertinoPageTransitionsBuilder(),
        },
      ),
      textSelectionTheme: TextSelectionThemeData(
        cursorColor: textPrimary,
        selectionColor: secondary.withValues(alpha: 0.35),
        selectionHandleColor: secondary,
      ),
      appBarTheme: AppBarTheme(
        backgroundColor: background,
        foregroundColor: textPrimary,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        titleSpacing: AppSpacing.xxs,
        titleTextStyle: textTheme.titleLarge,
        shape: Border(bottom: BorderSide(color: palette.border)),
      ),
      cardTheme: CardThemeData(
        color: surface,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: const RoundedRectangleBorder(borderRadius: AppRadius.lgAll),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          minimumSize: buttonSize,
          shape: buttonShape,
          textStyle: buttonText,
          backgroundColor: primary,
          foregroundColor: onPrimary,
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          minimumSize: buttonSize,
          shape: buttonShape,
          textStyle: buttonText,
          foregroundColor: textPrimary,
          side: BorderSide(color: controlBorder),
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          minimumSize: const Size(48, 48),
          shape: buttonShape,
          textStyle: textTheme.labelLarge,
          foregroundColor: textPrimary,
        ),
      ),
      iconButtonTheme: IconButtonThemeData(
        style: IconButton.styleFrom(foregroundColor: textSecondary),
      ),
      floatingActionButtonTheme: FloatingActionButtonThemeData(
        backgroundColor: surface,
        foregroundColor: textPrimary,
        elevation: 2,
        shape: RoundedRectangleBorder(
          borderRadius: AppRadius.mdAll,
          side: BorderSide(color: palette.border),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: surface,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.md,
          vertical: AppSpacing.md,
        ),
        labelStyle: textTheme.bodyMedium,
        floatingLabelStyle: textTheme.labelLarge,
        hintStyle: textTheme.bodyMedium?.copyWith(color: palette.textMuted),
        prefixIconColor: textSecondary,
        suffixIconColor: textSecondary,
        errorStyle: textTheme.bodySmall?.copyWith(color: colorScheme.error),
        border: inputBorder(controlBorder),
        enabledBorder: inputBorder(controlBorder),
        focusedBorder: inputBorder(textPrimary, 2),
        errorBorder: inputBorder(colorScheme.error),
        focusedErrorBorder: inputBorder(colorScheme.error, 2),
        disabledBorder: inputBorder(palette.border),
      ),
      chipTheme: ChipThemeData(
        color: WidgetStateProperty.resolveWith(
          (states) => states.contains(WidgetState.selected)
              ? primary
              : Colors.transparent,
        ),
        side: WidgetStateBorderSide.resolveWith(
          (states) => BorderSide(
            color: states.contains(WidgetState.selected)
                ? primary
                : controlBorder,
          ),
        ),
        shape: const RoundedRectangleBorder(borderRadius: AppRadius.smAll),
        showCheckmark: false,
        labelStyle: textTheme.labelLarge?.copyWith(
          color: WidgetStateColor.resolveWith(
            (states) =>
                states.contains(WidgetState.selected) ? onPrimary : textPrimary,
          ),
        ),
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.xs,
          vertical: AppSpacing.xxs,
        ),
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: surface,
        surfaceTintColor: Colors.transparent,
        showDragHandle: true,
        dragHandleColor: palette.textMuted,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(
            top: Radius.circular(AppRadius.xl),
          ),
        ),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: surface,
        surfaceTintColor: Colors.transparent,
        shape: const RoundedRectangleBorder(borderRadius: AppRadius.xlAll),
        titleTextStyle: textTheme.titleLarge,
        contentTextStyle: textTheme.bodyLarge?.copyWith(color: textSecondary),
        iconColor: textPrimary,
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: isDark ? AppColors.asphaltMuted : AppColors.asphalt,
        contentTextStyle: textTheme.bodyMedium?.copyWith(
          color: AppColors.textPrimaryDark,
        ),
        actionTextColor: AppColors.amberDark,
        shape: const RoundedRectangleBorder(borderRadius: AppRadius.mdAll),
        insetPadding: const EdgeInsets.all(AppSpacing.md),
      ),
      navigationDrawerTheme: NavigationDrawerThemeData(
        backgroundColor: surface,
        surfaceTintColor: Colors.transparent,
        indicatorColor: palette.surfaceMuted,
        indicatorShape: const RoundedRectangleBorder(
          borderRadius: AppRadius.mdAll,
        ),
        tileHeight: 52,
        labelTextStyle: WidgetStateProperty.resolveWith(
          (states) => textTheme.titleMedium?.copyWith(
            color: states.contains(WidgetState.disabled)
                ? palette.textMuted
                : states.contains(WidgetState.selected)
                ? textPrimary
                : textSecondary,
            fontWeight: states.contains(WidgetState.selected)
                ? FontWeight.w600
                : FontWeight.w500,
          ),
        ),
        iconTheme: WidgetStateProperty.resolveWith(
          (states) => IconThemeData(
            size: 22,
            color: states.contains(WidgetState.disabled)
                ? palette.textMuted
                : states.contains(WidgetState.selected)
                ? textPrimary
                : textSecondary,
          ),
        ),
      ),
      listTileTheme: ListTileThemeData(
        shape: const RoundedRectangleBorder(borderRadius: AppRadius.mdAll),
        iconColor: textSecondary,
        titleTextStyle: textTheme.titleSmall,
        subtitleTextStyle: textTheme.bodySmall,
        contentPadding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
        minTileHeight: 56,
      ),
      dividerTheme: DividerThemeData(
        color: palette.border,
        thickness: 1,
        space: 1,
      ),
      progressIndicatorTheme: ProgressIndicatorThemeData(
        color: textPrimary,
        linearTrackColor: palette.surfaceMuted,
        circularTrackColor: Colors.transparent,
        refreshBackgroundColor: surface,
      ),
      switchTheme: SwitchThemeData(
        trackOutlineColor: WidgetStateProperty.resolveWith(
          (states) => states.contains(WidgetState.selected)
              ? Colors.transparent
              : controlBorder,
        ),
      ),
      segmentedButtonTheme: SegmentedButtonThemeData(
        style: SegmentedButton.styleFrom(
          minimumSize: const Size(0, 48),
          shape: buttonShape,
          side: BorderSide(color: controlBorder),
          selectedBackgroundColor: primary,
          selectedForegroundColor: onPrimary,
          foregroundColor: textPrimary,
          textStyle: textTheme.labelLarge,
        ),
      ),
      tooltipTheme: TooltipThemeData(
        decoration: BoxDecoration(
          color: isDark ? AppColors.plate : AppColors.asphalt,
          borderRadius: AppRadius.smAll,
        ),
        textStyle: textTheme.bodySmall?.copyWith(
          color: isDark ? AppColors.plateInk : AppColors.textPrimaryDark,
        ),
      ),
    );
  }
}
