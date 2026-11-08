import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:geolocator/geolocator.dart';
import 'package:taxivip_driver/providers/auth_providers.dart';
import 'package:taxivip_driver/providers/navigation_providers.dart';
import 'package:taxivip_driver/services/backend_api.dart';

/// Cada cuánto se envía la ubicación del conductor al backend.
const locationReportInterval = Duration(minutes: 1);

/// Entre dos envíos pasa al menos esto: con la app abierta, el reloj de primer
/// plano y el de segundo plano no mandan la misma ubicación dos veces.
const _minimoEntreEnvios = Duration(seconds: 45);

/// Envía la ubicación del conductor al backend (`conductores.ultima_lat` /
/// `ultima_lng`) cada [locationReportInterval], con sesión de conductor.
///
/// - Con la app abierta: siempre, como antes.
/// - Con la app en segundo plano o la pantalla apagada: solo mientras el
///   backend responda `en_turno` (dentro de su turno o con un viaje activo).
///   En Android corre como servicio en primer plano, con una notificación
///   fija; si no, el sistema detiene la app y el conductor deja de recibir
///   ofertas (el backend solo usa ubicaciones de los últimos 15 minutos).
///
/// Fuera del turno no se le sigue: el envío en segundo plano se detiene y la
/// notificación desaparece. Al empezar el turno con la app cerrada, se
/// reanuda la próxima vez que la abra.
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

  /// Reloj de primer plano (app abierta, sin el envío de segundo plano).
  Timer? _timer;

  /// Envío de segundo plano (servicio en primer plano de Android).
  StreamSubscription<Position>? _segundoPlano;
  bool _iniciando = false;

  /// Último `en_turno` del backend. Hasta saberlo, no se sigue en segundo
  /// plano: el primer envío (con la app abierta) lo dice.
  bool _enTurno = false;

  bool _sending = false;
  DateTime? _ultimoEnvio;

  bool get _abierta =>
      WidgetsBinding.instance.lifecycleState == AppLifecycleState.resumed;

  void _update() {
    final acceso = _accessGranted.value;

    // Segundo plano: Android solo deja iniciarlo con la app en pantalla; una
    // vez iniciado sigue aunque la cierre o apague la pantalla.
    if (acceso && _enTurno) {
      if (_segundoPlano == null && _abierta) unawaited(_iniciarSegundoPlano());
    } else {
      _detenerSegundoPlano();
    }

    // Primer plano: con la app abierta, mientras no corra el de segundo plano.
    if (acceso && _abierta && _segundoPlano == null) {
      if (_timer != null) return;
      unawaited(_reportarAhora());
      _timer = Timer.periodic(
        locationReportInterval,
        (_) => unawaited(_reportarAhora()),
      );
    } else {
      _timer?.cancel();
      _timer = null;
    }
  }

  Future<void> _iniciarSegundoPlano() async {
    if (_iniciando || _segundoPlano != null) return;
    _iniciando = true;
    try {
      // Pide el permiso si hace falta, con el mismo flujo que el mapa.
      await getDriverPosition();
      if (!_accessGranted.value || !_enTurno) return; // cambió mientras tanto
      _segundoPlano =
          Geolocator.getPositionStream(
            locationSettings: _ajustesSegundoPlano(),
          ).listen(
            (posicion) => unawaited(_enviar(posicion)),
            onError: (Object error) {
              // Sin permiso o sin GPS: se vuelve al envío con la app
              // abierta y se reintenta cuando el backend diga en_turno.
              debugPrint('Ubicación en segundo plano detenida: $error');
              _detenerSegundoPlano();
              _update();
            },
          );
    } on Object catch (error) {
      debugPrint('No se pudo iniciar la ubicación en segundo plano: $error');
    } finally {
      _iniciando = false;
    }
    _update();
  }

  void _detenerSegundoPlano() {
    unawaited(_segundoPlano?.cancel());
    _segundoPlano = null;
  }

  static LocationSettings _ajustesSegundoPlano() {
    if (defaultTargetPlatform != TargetPlatform.android) {
      return const LocationSettings(accuracy: LocationAccuracy.high);
    }
    // Sin filtro de distancia (el valor por defecto es 0): cada minuto aunque
    // no se mueva, porque un conductor estacionado esperando servicio también
    // tiene que tener la ubicación al día.
    return AndroidSettings(
      accuracy: LocationAccuracy.high,
      intervalDuration: locationReportInterval,
      foregroundNotificationConfig: const ForegroundNotificationConfig(
        notificationTitle: 'TaxiVIP Driver',
        notificationText:
            'Compartiendo tu ubicación durante tu turno para recibir '
            'servicios cercanos.',
        notificationChannelName: 'Ubicación durante el turno',
        enableWakeLock: true,
        setOngoing: true,
      ),
    );
  }

  Future<void> _reportarAhora() async {
    try {
      await _enviar(await getDriverPosition());
    } on Object catch (error) {
      // Sin permiso, sin GPS o sin conexión: se reintenta en el siguiente
      // ciclo; no se interrumpe al conductor.
      debugPrint('No se pudo enviar la ubicación: $error');
    }
  }

  Future<void> _enviar(Position posicion) async {
    final ahora = DateTime.now();
    final ultimo = _ultimoEnvio;
    if (_sending ||
        (ultimo != null && ahora.difference(ultimo) < _minimoEntreEnvios)) {
      return;
    }
    _sending = true;
    try {
      final enTurno = await _api.enviarUbicacion(
        lat: posicion.latitude,
        lng: posicion.longitude,
      );
      _ultimoEnvio = ahora;
      // Un backend viejo no responde en_turno: se sigue enviando.
      final nuevo = enTurno ?? true;
      if (nuevo != _enTurno) {
        _enTurno = nuevo;
        _update();
      }
    } on Object catch (error) {
      debugPrint('No se pudo enviar la ubicación: $error');
    } finally {
      _sending = false;
    }
  }

  void dispose() {
    _timer?.cancel();
    _detenerSegundoPlano();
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
