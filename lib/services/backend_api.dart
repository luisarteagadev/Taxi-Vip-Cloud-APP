import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:taxivip_driver/core/config/env.dart';
import 'package:taxivip_driver/services/supabase_client.dart';

/// Error de una ruta del backend. [mensaje] viene del campo `error` de la
/// respuesta, ya en español y listo para mostrar.
class BackendException implements Exception {
  const BackendException(this.status, this.mensaje);

  /// Código HTTP; `null` si no hubo respuesta (sin conexión, timeout).
  final int? status;
  final String mensaje;

  @override
  String toString() => 'BackendException($status): $mensaje';
}

/// Cliente de las rutas `/conductor/...` del backend del panel
/// (ver API_CONDUCTOR.md). La app LEE de Supabase y ESCRIBE por aquí.
class BackendApi {
  BackendApi(SupabaseClient supabase, {Dio? dio})
    : _dio =
          dio ??
          Dio(
            BaseOptions(
              // Sin --dart-define-from-file el analizador lo ve como '' (el
              // valor por defecto); en tiempo de compilación sí tiene valor.
              // ignore: avoid_redundant_argument_values
              baseUrl: Env.backendUrl,
              connectTimeout: const Duration(seconds: 10),
              receiveTimeout: const Duration(seconds: 20),
            ),
          ) {
    // supabase_flutter renueva el token solo: se toma de la sesión actual
    // justo antes de cada llamada.
    _dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: (options, handler) {
          final token = supabase.auth.currentSession?.accessToken;
          if (token != null) {
            options.headers['Authorization'] = 'Bearer $token';
          }
          handler.next(options);
        },
      ),
    );
  }

  final Dio _dio;

  Future<T> _get<T>(String ruta, {Map<String, dynamic>? query}) async {
    try {
      final response = await _dio.get<T>(ruta, queryParameters: query);
      return response.data as T;
    } on DioException catch (e) {
      throw _mapError(e);
    }
  }

  Future<void> _post(String ruta, [Map<String, dynamic>? body]) async {
    try {
      await _dio.post<void>(ruta, data: body ?? const <String, dynamic>{});
    } on DioException catch (e) {
      throw _mapError(e);
    }
  }

  Future<void> _delete(String ruta, Map<String, dynamic> body) async {
    try {
      await _dio.delete<void>(ruta, data: body);
    } on DioException catch (e) {
      throw _mapError(e);
    }
  }

  /// Ofertas vigentes del conductor (`GET /conductor/ofertas`): como mucho
  /// una. Cada una trae el detalle del servicio, `asignacion_id` y
  /// `vence_en`.
  Future<List<dynamic>> ofertas() => _get<List<dynamic>>('/conductor/ofertas');

  /// Acepta la oferta (`POST /conductor/ofertas/:asignacionId/aceptar`): el
  /// servicio queda asignado a él y el pasajero recibe sus datos. 409 si ya
  /// venció o la tomó otro conductor.
  Future<void> aceptarOferta(String asignacionId) =>
      _post('/conductor/ofertas/$asignacionId/aceptar');

  /// Rechaza la oferta: pasa al siguiente conductor.
  Future<void> rechazarOferta(String asignacionId) =>
      _post('/conductor/ofertas/$asignacionId/rechazar');

  /// Registra el token de notificaciones de este celular
  /// (`POST /conductor/dispositivo`): por ahí llegan las ofertas.
  Future<void> registrarDispositivo({
    required String token,
    required String plataforma,
  }) => _post('/conductor/dispositivo', {
    'token': token,
    'plataforma': plataforma,
  });

  /// Al cerrar sesión: este celular deja de recibir notificaciones.
  Future<void> quitarDispositivo(String token) =>
      _delete('/conductor/dispositivo', {'token': token});

  /// Guarda la ubicación actual del conductor (`POST /conductor/ubicacion`).
  /// El backend además avisa al pasajero si está a 500 m o menos del recojo.
  ///
  /// Devuelve `en_turno`: si debe seguir enviándola en segundo plano (está en
  /// su turno o tiene un viaje activo). `null` si el backend no lo dice.
  /// `enTurno`: si debe seguir mandándola en segundo plano (null con un
  /// backend viejo). `viajeActivo`: tiene un viaje en curso; entonces la manda
  /// cada pocos segundos para que el mapa del pasajero no quede atrasado.
  Future<({bool? enTurno, bool viajeActivo})> enviarUbicacion({
    required double lat,
    required double lng,
  }) async {
    try {
      final response = await _dio.post<Map<String, dynamic>>(
        '/conductor/ubicacion',
        data: {'lat': lat, 'lng': lng},
      );
      final enTurno = response.data?['en_turno'];
      return (
        enTurno: enTurno is bool ? enTurno : null,
        viajeActivo: response.data?['viaje_activo'] == true,
      );
    } on DioException catch (e) {
      throw _mapError(e);
    }
  }

  /// Cambia la contraseña con sesión (`POST /auth/cambiar-contrasena`).
  /// Obligatorio en el primer ingreso cuando la puso el administrador.
  Future<void> cambiarContrasena({
    required String actual,
    required String nueva,
  }) => _post('/auth/cambiar-contrasena', {'actual': actual, 'nueva': nueva});

  /// "¿Olvidaste tu contraseña?" (`POST /auth/recuperar`, sin sesión): manda
  /// un código de 6 dígitos al correo si tiene cuenta activa (responde lo
  /// mismo si no). Devuelve en cuántos segundos se puede pedir otro.
  Future<int> solicitarRecuperacion(String correo) async {
    try {
      final response = await _dio.post<Map<String, dynamic>>(
        '/auth/recuperar',
        data: {'correo': correo},
      );
      final segundos = response.data?['reenvio_en'];
      return segundos is num ? segundos.toInt() : 60;
    } on DioException catch (e) {
      throw _mapError(e);
    }
  }

  /// Cambia la contraseña con el código del correo
  /// (`POST /auth/recuperar/confirmar`, sin sesión).
  Future<void> confirmarRecuperacion({
    required String correo,
    required String codigo,
    required String password,
  }) => _post('/auth/recuperar/confirmar', {
    'correo': correo,
    'codigo': codigo,
    'password': password,
  });

  /// Detalle de un servicio asignado (`GET /conductor/servicios/:id`). 404 si
  /// ya no es suyo (p. ej. la central lo reasignó).
  Future<Map<String, dynamic>> detalleServicio(String servicioId) =>
      _get<Map<String, dynamic>>('/conductor/servicios/$servicioId');

  /// Detalle de un servicio terminado suyo (`GET /conductor/historial/:id`):
  /// lo mismo que [detalleServicio] más `tiempos` y `motivo_cancelacion`.
  /// Sirve también para los cancelados, que [detalleServicio] ya no devuelve.
  Future<Map<String, dynamic>> detalleHistorial(String servicioId) =>
      _get<Map<String, dynamic>>('/conductor/historial/$servicioId');

  /// Avanza su viaje un paso (`POST /conductor/servicios/:id/estado`):
  /// asignado → en_camino → llego → en_curso → finalizado.
  Future<void> cambiarEstado(String servicioId, String estado) => _post(
    '/conductor/servicios/$servicioId/estado',
    {'estado': estado},
  );

  /// Marca que cobró el efectivo (`POST /conductor/servicios/:id/cobrado`).
  Future<void> marcarCobrado(String servicioId) =>
      _post('/conductor/servicios/$servicioId/cobrado');

  /// Tiempo y km desde ([lat], [lng]) hasta el recojo, y del recojo al destino
  /// (`GET /conductor/servicios/:id/estimacion`). Sin posición, solo el viaje.
  Future<Map<String, dynamic>> estimacion(
    String servicioId, {
    double? lat,
    double? lng,
  }) => _get<Map<String, dynamic>>(
    '/conductor/servicios/$servicioId/estimacion',
    query: {'lat': ?lat, 'lng': ?lng},
  );

  /// Servicios pasados del conductor (`GET /conductor/historial`), del más
  /// reciente al más antiguo: `{items, pagina, hay_mas}`. [estado]: `todos`,
  /// `finalizado` o `cancelado`; [desde] y [hasta]: días `YYYY-MM-DD` (hora
  /// de Lima, inclusivos).
  Future<Map<String, dynamic>> historial({
    required String estado,
    required String desde,
    required String hasta,
    int pagina = 1,
  }) => _get<Map<String, dynamic>>(
    '/conductor/historial',
    query: {'estado': estado, 'desde': desde, 'hasta': hasta, 'pagina': pagina},
  );

  /// Resumen del día para el Inicio (`GET /conductor/resumen-hoy`):
  /// `{fecha, servicios, ingresos}`.
  Future<Map<String, dynamic>> resumenHoy() =>
      _get<Map<String, dynamic>>('/conductor/resumen-hoy');

  /// Ingresos del día (`GET /conductor/ingresos`): `{fecha, resumen, items}`
  /// con tarifa, comisión y neto de cada servicio de hoy (docs/INGRESOS.md).
  Future<Map<String, dynamic>> ingresosHoy() =>
      _get<Map<String, dynamic>>('/conductor/ingresos');

  /// Su horario del día (`GET /conductor/horario`): el actual, los turnos
  /// estándar, si ya eligió hoy, el pedido de cambio pendiente y su estado.
  Future<Map<String, dynamic>> horario() =>
      _get<Map<String, dynamic>>('/conductor/horario');

  /// Elige su horario (`POST /conductor/horario`): un turno estándar
  /// ([turno]) o uno personalizado ([horaInicio]–[horaFin], "HH:MM"). La
  /// primera vez del día se aplica; después queda pendiente de aprobación.
  /// Devuelve `aplicado`, `pendiente` o `sin_cambios`.
  Future<String> elegirHorario({
    int? turno,
    String? horaInicio,
    String? horaFin,
    String? motivo,
  }) async {
    try {
      final response = await _dio.post<Map<String, dynamic>>(
        '/conductor/horario',
        data: {
          'turno': ?turno,
          'hora_inicio': ?horaInicio,
          'hora_fin': ?horaFin,
          'motivo': ?motivo,
        },
      );
      return response.data?['resultado']?.toString() ?? 'aplicado';
    } on DioException catch (e) {
      throw _mapError(e);
    }
  }

  /// Retira su pedido de cambio de horario (`DELETE /conductor/horario/pedido`).
  Future<void> cancelarPedidoHorario() =>
      _delete('/conductor/horario/pedido', const {});

  /// Alerta de pánico (`POST /conductor/panico`): la central recibe dónde
  /// está el conductor y, si lo hay, el servicio en curso. Ruta pendiente en
  /// el backend; el contrato está en docs/PANICO.md.
  Future<void> enviarPanico({
    required double lat,
    required double lng,
    String? servicioId,
  }) => _post('/conductor/panico', {
    'lat': lat,
    'lng': lng,
    'servicio_id': ?servicioId,
  });

  static BackendException _mapError(DioException e) {
    final response = e.response;
    if (response == null) {
      return const BackendException(
        null,
        'No se pudo conectar con el servidor. Verifica tu conexión.',
      );
    }
    final data = response.data;
    final mensaje = data is Map && data['error'] is String
        ? data['error'] as String
        : 'Error ${response.statusCode} del servidor.';
    return BackendException(response.statusCode, mensaje);
  }
}

final backendApiProvider = Provider<BackendApi>((ref) {
  return BackendApi(ref.watch(supabaseClientProvider));
});
