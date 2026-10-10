import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:taxivip_driver/core/theme/app_theme.dart';
import 'package:taxivip_driver/flavors.dart';
import 'package:taxivip_driver/providers/theme_providers.dart';
import 'package:taxivip_driver/router.dart';
import 'package:taxivip_driver/services/location_reporter.dart';

class App extends ConsumerWidget {
  const App({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final router = ref.watch(routerProvider);
    // Mantiene vivo el envío periódico de la ubicación del conductor.
    ref.watch(locationReporterProvider);

    return MaterialApp.router(
      title: F.title,
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      darkTheme: AppTheme.dark,
      themeMode: ref.watch(themeModeProvider),
      routerConfig: router,
    );
  }
}
