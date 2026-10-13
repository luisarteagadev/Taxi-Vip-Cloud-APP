import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:geolocator/geolocator.dart';
import 'package:taxivip_driver/providers/navigation_providers.dart';
import 'package:taxivip_driver/providers/servicios_providers.dart';
import 'package:taxivip_driver/services/backend_api.dart';

/// Estado de la alerta de pánico. Vive mientras la app esté abierta: el
/// botón lo muestra igual en todas las pantallas.
sealed class PanicoEstado {
  const PanicoEstado();
}

class PanicoInactivo extends PanicoEstado {
  const PanicoInactivo();
}

class PanicoEnviando extends PanicoEstado {
  const PanicoEnviando();
}

/// La central recibió la alerta a las [enviadaEn].
class PanicoEnviado extends PanicoEstado {
  const PanicoEnviado(this.enviadaEn);

  final DateTime enviadaEn;
}

/// No salió (sin ubicación, sin conexión o error del servidor).
class PanicoFallido extends PanicoEstado {
  const PanicoFallido(this.mensaje);

  final String mensaje;
}

final panicoProvider = NotifierProvider<PanicoNotifier, PanicoEstado>(
  PanicoNotifier.new,
);

class PanicoNotifier extends Notifier<PanicoEstado> {
  static const _intentos = 3;
  static const _esperaEntreIntentos = Duration(seconds: 2);

  @override
  PanicoEstado build() => const PanicoInactivo();

  /// Envía la alerta con la ubicación actual. [servicioId]: el servicio que
  /// se está viendo; sin él se usa el viaje en marcha, si hay uno.
  Future<void> disparar({String? servicioId}) async {
    if (state is PanicoEnviando) return;
    state = const PanicoEnviando();

    final posicion = await _posicion();
    if (posicion == null) {
      state = const PanicoFallido(
        'No se pudo obtener tu ubicación. Activa el GPS y vuelve a intentar.',
      );
      return;
    }
    final servicio = servicioId ?? await _servicioEnMarcha();

    // Sin señal es común en la calle: se reintenta antes de rendirse. Un 4xx
    // no se arregla reintentando.
    for (var intento = 1; ; intento++) {
      try {
        await ref
            .read(backendApiProvider)
            .enviarPanico(
              lat: posicion.latitude,
              lng: posicion.longitude,
              servicioId: servicio,
            );
        state = PanicoEnviado(DateTime.now());
        return;
      } on BackendException catch (e) {
        final reintentable = e.status == null || e.status! >= 500;
        if (!reintentable || intento == _intentos) {
          state = PanicoFallido(e.mensaje);
          return;
        }
        await Future<void>.delayed(_esperaEntreIntentos);
      }
    }
  }

  /// Oculta el aviso de la alerta en la app (no cambia nada en la central).
  void ocultar() => state = const PanicoInactivo();

  /// Posición fresca; si el GPS tarda, la última conocida.
  Future<Position?> _posicion() async {
    try {
      return await getDriverPosition().timeout(const Duration(seconds: 6));
    } on Object catch (error) {
      debugPrint('Pánico sin posición fresca: $error');
    }
    try {
      return await Geolocator.getLastKnownPosition();
    } on Object catch (_) {
      return null;
    }
  }

  /// Id del viaje en marcha (en camino, en el recojo o en viaje), o null.
  Future<String?> _servicioEnMarcha() async {
    try {
      final servicios = await ref
          .read(misServiciosProvider.future)
          .timeout(const Duration(seconds: 3));
      for (final s in servicios) {
        if (const {'en_camino', 'llego', 'en_curso'}.contains(s.estado)) {
          return s.id;
        }
      }
    } on Object catch (error) {
      debugPrint('Pánico sin servicio: $error');
    }
    return null;
  }
}
