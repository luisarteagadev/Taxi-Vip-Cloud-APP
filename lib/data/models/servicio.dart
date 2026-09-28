/// Servicio de la bolsa, tal como lo devuelve `GET /conductor/bolsa`.
///
/// Solo trae datos del viaje y lo que recibe el conductor: ni el pasajero ni
/// la tarifa que paga el cliente. Todos salvo `id` son opcionales porque la
/// central puede dejarlos vacíos.
class Servicio {
  const Servicio({
    required this.id,
    this.tipoServicio,
    this.fechaHoraRecojo,
    this.programado = false,
    this.tipoVehiculo,
    this.origen,
    this.destino,
    this.pagoConductor,
    this.medioPago,
    this.haciaRecojo,
  });

  factory Servicio.fromMap(Map<String, dynamic> map) {
    final fecha = map['fecha_hora'];
    return Servicio(
      id: map['id'].toString(),
      tipoServicio: map['tipo_servicio']?.toString(),
      fechaHoraRecojo: fecha == null
          ? null
          : DateTime.tryParse(fecha.toString())?.toLocal(),
      programado: map['programado'] == true,
      tipoVehiculo: map['tipo_vehiculo']?.toString(),
      origen: Parada.fromMap(map['origen']),
      destino: Parada.fromMap(map['destino']),
      pagoConductor: _toDouble(map['pago_conductor']),
      medioPago: map['medio_pago']?.toString(),
      haciaRecojo: Tramo.fromMap(map['hacia_recojo']),
    );
  }

  final String id;

  /// `punto_a_punto`, `hacia_aeropuerto` o `desde_aeropuerto`.
  final String? tipoServicio;

  /// Hora del recojo (puede ser un servicio programado para otro día).
  final DateTime? fechaHoraRecojo;

  /// `true` si el recojo es para más adelante: todavía no es momento de ir.
  final bool programado;

  /// `auto`, `camioneta`, `van` o `coaster`.
  final String? tipoVehiculo;
  final Parada? origen;
  final Parada? destino;

  /// Lo que recibe el conductor (80 %), no lo que paga el cliente.
  final double? pagoConductor;

  /// `efectivo`, `yape` o `credito_corporativo`.
  final String? medioPago;

  /// Tiempo y km de manejo desde el conductor hasta el recojo. Solo si la
  /// bolsa se pidió con su posición y ORS respondió.
  final Tramo? haciaRecojo;
}

/// Origen o destino de un servicio.
class Parada {
  const Parada({this.direccion, this.lat, this.lng});

  final String? direccion;
  final double? lat;
  final double? lng;

  static Parada? fromMap(Object? map) {
    if (map is! Map) return null;
    return Parada(
      direccion: map['direccion']?.toString(),
      lat: _toDouble(map['lat']),
      lng: _toDouble(map['lng']),
    );
  }
}

/// Distancia y tiempo de manejo de un tramo (OpenRouteService, sin tráfico
/// en tiempo real).
class Tramo {
  const Tramo({required this.distanciaKm, required this.duracionMin});

  final double distanciaKm;
  final int duracionMin;

  static Tramo? fromMap(Object? map) {
    if (map is! Map) return null;
    final km = _toDouble(map['distancia_km']);
    final min = _toDouble(map['duracion_min']);
    if (km == null || min == null) return null;
    return Tramo(distanciaKm: km, duracionMin: min.round());
  }
}

/// Respuesta de `GET /conductor/servicios/:id/estimacion`.
class Estimacion {
  const Estimacion({this.haciaRecojo, this.viaje});

  factory Estimacion.fromMap(Map<String, dynamic> map) => Estimacion(
    haciaRecojo: Tramo.fromMap(map['hacia_recojo']),
    viaje: Tramo.fromMap(map['viaje']),
  );

  /// Desde la posición del conductor hasta el punto de recojo.
  final Tramo? haciaRecojo;

  /// Del punto de recojo al destino.
  final Tramo? viaje;
}

// El backend manda los numeric de Postgres a veces como número y a veces
// como texto ("-12.099000").
double? _toDouble(Object? value) =>
    value is num ? value.toDouble() : double.tryParse(value?.toString() ?? '');

/// Servicio tomado por el conductor, tal como lo devuelve
/// `GET /conductor/servicios/:id`. A diferencia de [Servicio] (bolsa), trae
/// el nombre del pasajero y cómo paga; nunca su teléfono ni la tarifa del
/// cliente.
class ServicioDetalle {
  const ServicioDetalle({
    required this.id,
    required this.estado,
    this.siguienteEstado,
    this.tipoServicio,
    this.fechaHoraRecojo,
    this.programado = false,
    this.tipoVehiculo,
    this.observaciones,
    this.origen,
    this.destino,
    this.numeroVuelo,
    this.pasajero,
    this.pagoConductor,
    this.medioPago,
    this.cobrar,
    this.cobrado = false,
  });

  factory ServicioDetalle.fromMap(Map<String, dynamic> map) {
    final fecha = map['fecha_hora'];
    final pago = map['pago'];
    return ServicioDetalle(
      id: map['id'].toString(),
      estado: map['estado']?.toString() ?? '',
      siguienteEstado: map['siguiente_estado']?.toString(),
      tipoServicio: map['tipo_servicio']?.toString(),
      fechaHoraRecojo: fecha == null
          ? null
          : DateTime.tryParse(fecha.toString())?.toLocal(),
      programado: map['programado'] == true,
      tipoVehiculo: map['tipo_vehiculo']?.toString(),
      observaciones: map['observaciones']?.toString(),
      origen: Parada.fromMap(map['origen']),
      destino: Parada.fromMap(map['destino']),
      numeroVuelo: map['numero_vuelo']?.toString(),
      pasajero: map['pasajero']?.toString(),
      pagoConductor: _toDouble(map['pago_conductor']),
      medioPago: pago is Map ? pago['medio']?.toString() : null,
      cobrar: pago is Map ? _toDouble(pago['cobrar']) : null,
      cobrado: pago is Map && pago['cobrado'] == true,
    );
  }

  final String id;

  /// `asignado` → `en_camino` → `llego` → `en_curso` → `finalizado`
  /// (o `cancelado` por la central).
  final String estado;

  /// El paso que el conductor puede marcar ahora; null si no le toca ninguno.
  final String? siguienteEstado;
  final String? tipoServicio;
  final DateTime? fechaHoraRecojo;
  final bool programado;
  final String? tipoVehiculo;

  /// Indicaciones de la central.
  final String? observaciones;
  final Parada? origen;
  final Parada? destino;
  final String? numeroVuelo;

  /// Nombre del pasajero (sin teléfono).
  final String? pasajero;

  /// Lo que recibe el conductor.
  final double? pagoConductor;

  /// `efectivo`, `yape` o `credito_corporativo`.
  final String? medioPago;

  /// Lo que debe cobrarle al pasajero en efectivo; null si no cobra nada.
  final double? cobrar;

  /// Si ya marcó que cobró el efectivo.
  final bool cobrado;

  /// Ya llegó al recojo: la navegación pasa a apuntar al destino.
  bool get haciaDestino => estado == 'en_curso';
}
