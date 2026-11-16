import 'dart:async';

import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:taxivip_driver/providers/auth_providers.dart';
import 'package:taxivip_driver/providers/horario_providers.dart';
import 'package:taxivip_driver/providers/ofertas_providers.dart';
import 'package:taxivip_driver/providers/servicios_providers.dart';
import 'package:taxivip_driver/router.dart';
import 'package:taxivip_driver/services/backend_api.dart';

/// Para mostrar avisos (SnackBar) fuera de una pantalla, como al llegar una
/// notificación con la app abierta. Va en `MaterialApp.router`.
final scaffoldMessengerKey = GlobalKey<ScaffoldMessengerState>();

/// Notificaciones push (Firebase Cloud Messaging): por aquí le llegan al
/// conductor las ofertas, cancelaciones y reasignaciones; el bot ya no le
/// escribe por WhatsApp.
///
/// Con sesión de conductor registra el token del celular en el backend.
/// - App cerrada o en segundo plano: el sistema muestra la notificación; al
///   tocarla se abre Servicios.
/// - App abierta: suena una alerta y sale un aviso con "Ver".
///
/// Sin Firebase configurado no hace nada (las ofertas se ven igual con la
/// app abierta, ver [misOfertasProvider]).
class PushService {
  PushService(this._ref) : _accessGranted = _ref.read(accessGrantedProvider) {
    _accessGranted.addListener(_update);
    _update();
  }

  final Ref _ref;
  final ValueNotifier<bool> _accessGranted;
  final _suscripciones = <StreamSubscription<Object?>>[];
  bool _activo = false;

  static bool get _disponible => Firebase.apps.isNotEmpty;

  void _update() {
    if (!_disponible) return;
    if (_accessGranted.value && !_activo) {
      _activo = true;
      unawaited(_iniciar());
    } else if (!_accessGranted.value && _activo) {
      _activo = false;
      _cancelar();
    }
  }

  Future<void> _iniciar() async {
    final fcm = FirebaseMessaging.instance;
    try {
      await fcm.requestPermission();
      final token = await fcm.getToken();
      if (token != null) await _registrar(token);
    } on Object catch (error) {
      debugPrint('No se pudieron activar las notificaciones: $error');
    }
    // Pudo cerrar sesión mientras tanto.
    if (!_activo) return;

    _suscripciones
      ..add(fcm.onTokenRefresh.listen((t) => unawaited(_registrar(t))))
      ..add(FirebaseMessaging.onMessage.listen(_alRecibir))
      ..add(FirebaseMessaging.onMessageOpenedApp.listen(_alAbrir));

    // La app se abrió tocando una notificación.
    final inicial = await fcm.getInitialMessage();
    if (inicial != null) _alAbrir(inicial);
  }

  Future<void> _registrar(String token) async {
    try {
      await _ref
          .read(backendApiProvider)
          .registrarDispositivo(
            token: token,
            plataforma: defaultTargetPlatform == TargetPlatform.iOS
                ? 'ios'
                : 'android',
          );
    } on Object catch (error) {
      // Se reintenta en el próximo inicio de sesión o cambio de token.
      debugPrint('No se pudo registrar el celular: $error');
    }
  }

  /// Notificación con la app abierta: el sistema no la muestra, así que se
  /// avisa aquí con sonido y un aviso para ir a verla.
  void _alRecibir(RemoteMessage mensaje) {
    _refrescar();
    final esHorario = mensaje.data['tipo'] == 'horario';
    unawaited(SystemSound.play(SystemSoundType.alert));
    unawaited(HapticFeedback.heavyImpact());

    final notificacion = mensaje.notification;
    scaffoldMessengerKey.currentState
      ?..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          duration: const Duration(seconds: 10),
          content: Text(
            [
              notificacion?.title,
              notificacion?.body,
            ].whereType<String>().join('\n'),
          ),
          action: SnackBarAction(
            label: 'Ver',
            onPressed: esHorario ? _irAlInicio : _irAServicios,
          ),
        ),
      );
  }

  /// Tocó la notificación (app en segundo plano o cerrada).
  void _alAbrir(RemoteMessage mensaje) {
    _refrescar();
    // La central respondió su pedido de cambio de horario: está en el Inicio.
    if (mensaje.data['tipo'] == 'horario') {
      _irAlInicio();
    } else {
      _irAServicios();
    }
  }

  void _refrescar() {
    _ref
      ..invalidate(misOfertasProvider)
      ..invalidate(misServiciosProvider)
      ..invalidate(horarioHoyProvider);
  }

  void _irAlInicio() => _ref.read(routerProvider).go('/home');

  // Las ofertas y los servicios asignados están en Servicios.
  void _irAServicios() => _ref.read(routerProvider).go('/services');

  /// Al cerrar sesión: este celular deja de recibir las notificaciones de
  /// este conductor. Se llama ANTES de cerrar la sesión (el backend la pide).
  Future<void> olvidarCelular() async {
    if (!_disponible) return;
    try {
      final token = await FirebaseMessaging.instance.getToken();
      if (token != null) {
        await _ref.read(backendApiProvider).quitarDispositivo(token);
      }
    } on Object catch (error) {
      debugPrint('No se pudo quitar el celular: $error');
    }
  }

  void _cancelar() {
    for (final s in _suscripciones) {
      unawaited(s.cancel());
    }
    _suscripciones.clear();
  }

  void dispose() {
    _accessGranted.removeListener(_update);
    _cancelar();
  }
}

final pushServiceProvider = Provider<PushService>((ref) {
  final servicio = PushService(ref);
  ref.onDispose(servicio.dispose);
  return servicio;
});
