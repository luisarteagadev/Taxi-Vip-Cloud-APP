import 'package:flutter/material.dart';
import 'package:taxivip_driver/core/theme/app_colors.dart';
import 'package:taxivip_driver/core/theme/app_spacing.dart';

enum SnackType { info, success, error }

/// Mensaje breve abajo de la pantalla con icono según [type]. Reemplaza al
/// anterior si había uno visible.
void showAppSnackBar(
  BuildContext context,
  String message, {
  SnackType type = SnackType.info,
}) {
  showAppSnackBarOn(
    ScaffoldMessenger.of(context),
    Theme.of(context),
    message,
    type: type,
  );
}

/// Igual que [showAppSnackBar], para usar después de un `await` con el
/// messenger y el tema ya capturados (el `context` pudo desmontarse).
void showAppSnackBarOn(
  ScaffoldMessengerState messenger,
  ThemeData theme,
  String message, {
  SnackType type = SnackType.info,
}) {
  final palette = theme.extension<AppPalette>()!;
  final (icon, color) = switch (type) {
    SnackType.info => (Icons.info_outline_rounded, palette.info),
    SnackType.success => (Icons.check_circle_outline_rounded, palette.success),
    SnackType.error => (Icons.error_outline_rounded, theme.colorScheme.error),
  };

  messenger
    ..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(
        content: Row(
          children: [
            Icon(icon, color: color, size: 20),
            const SizedBox(width: AppSpacing.sm),
            Expanded(child: Text(message)),
          ],
        ),
      ),
    );
}
