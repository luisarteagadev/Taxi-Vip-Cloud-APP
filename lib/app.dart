import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:taxivip_driver/core/theme/app_theme.dart';
import 'package:taxivip_driver/flavors.dart';
import 'package:taxivip_driver/providers/theme_providers.dart';
import 'package:taxivip_driver/router.dart';
import 'package:taxivip_driver/services/location_reporter.dart';
import 'package:taxivip_driver/services/push_service.dart';

class App extends ConsumerWidget {
  const App({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final router = ref.watch(routerProvider);
    // Mantiene vivo el envío periódico de la ubicación del conductor.
    ref
      ..watch(locationReporterProvider)
      // Y las notificaciones push de ofertas, cancelaciones y reasignaciones.
      ..watch(pushServiceProvider);

    return MaterialApp.router(
      title: F.title,
      scaffoldMessengerKey: scaffoldMessengerKey,
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      darkTheme: AppTheme.dark,
      themeMode: ref.watch(themeModeProvider),
      routerConfig: router,
    );
  }
}
