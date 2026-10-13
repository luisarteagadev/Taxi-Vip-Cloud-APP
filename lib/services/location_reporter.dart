import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:taxivip_driver/providers/auth_providers.dart';
import 'package:taxivip_driver/providers/navigation_providers.dart';
import 'package:taxivip_driver/services/backend_api.dart';

/// Cada cuánto se envía la ubicación del conductor al backend.
const locationReportInterval = Duration(minutes: 1);

/// Envía la ubicación del conductor al backend (`conductores.ultima_lat` /
/// `ultima_lng`) cada [locationReportInterval].
///
/// Solo con la app abierta y con sesión de conductor: se detiene al pasar a
/// segundo plano o cerrar sesión, y al volver envía una de inmediato.
// TODO(ubicacion): segundo plano (permiso "todo el tiempo" + servicio en
// primer plano en Android), ver spec.md §14.
class LocationReporter {
  LocationReporter({
    required BackendApi api,
    required ValueListenable<bool> accessGranted,
  }) : _api = api,
       _accessGranted = accessGranted {
    _accessGranted.addListener(_update);
    _lifecycle = AppLifecycleListener(onStateChange: (_) => _update());
    _update();
  }

  final BackendApi _api;
  final ValueListenable<bool> _accessGranted;
  late final AppLifecycleListener _lifecycle;
  Timer? _timer;
  bool _sending = false;

  bool get _shouldRun =>
      _accessGranted.value &&
      WidgetsBinding.instance.lifecycleState == AppLifecycleState.resumed;

  void _update() {
    if (_shouldRun) {
      if (_timer != null) return;
      unawaited(_report());
      _timer = Timer.periodic(
        locationReportInterval,
        (_) => unawaited(_report()),
      );
    } else {
      _timer?.cancel();
      _timer = null;
    }
  }

  Future<void> _report() async {
    if (_sending) return;
    _sending = true;
    try {
      final position = await getDriverPosition();
      await _api.enviarUbicacion(
        lat: position.latitude,
        lng: position.longitude,
      );
    } on Object catch (error) {
      // Sin permiso, sin GPS o sin conexión: se reintenta en el siguiente
      // ciclo; no se interrumpe al conductor.
      debugPrint('No se pudo enviar la ubicación: $error');
    } finally {
      _sending = false;
    }
  }

  void dispose() {
    _timer?.cancel();
    _lifecycle.dispose();
    _accessGranted.removeListener(_update);
  }
}

final locationReporterProvider = Provider<LocationReporter>((ref) {
  final reporter = LocationReporter(
    api: ref.watch(backendApiProvider),
    accessGranted: ref.watch(accessGrantedProvider),
  );
  ref.onDispose(reporter.dispose);
  return reporter;
});
