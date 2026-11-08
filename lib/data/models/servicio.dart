/// Servicio del conductor para las listas: sus asignados (Servicios), sus
/// servicios pasados (Historial) y los de hoy con su tarifa y comisión
/// (Ingresos del día). Nunca trae el pasajero. Todos salvo `id` son
/// opcionales porque la central puede dejarlos vacíos.
class Servicio {
  const Servicio({
    required this.id,
    this.estado,
    this.tipoServicio,
    this.fechaHoraRecojo,
    this.terminadoEn,
    this.tipoVehiculo,
    this.origen,
    this.destino,
    this.pagoConductor,
    this.medioPago,
    this.tarifa,
    this.comision,
    this.reembolsos,
  });

  /// Desde el backend: `GET /conductor/historial` (trae lo que recibió el
  /// conductor) o `GET /conductor/ingresos` (además tarifa y comisión; ahí lo
  /// del conductor se llama `neto`).
  factory Servicio.fromMap(Map<String, dynamic> map) => Servicio(
    id: map['id'].toString(),
    estado: map['estado']?.toString(),
    tipoServicio: map['tipo_servicio']?.toString(),
    fechaHoraRecojo: _fecha(map['fecha_hora']),
    terminadoEn: _fecha(map['terminado_en']),
    tipoVehiculo: map['tipo_vehiculo']?.toString(),
    origen: Parada.fromMap(map['origen']),
    destino: Parada.fromMap(map['destino']),
    pagoConductor: _toDouble(map['pago_conductor'] ?? map['neto']),
    medioPago: map['medio_pago']?.toString(),
    tarifa: _toDouble(map['tarifa']),
    comision: _toDouble(map['comision']),
    reembolsos: _toDouble(map['reembolsos']),
  );

  /// Desde una fila de `servicios` en Supabase (la RLS del conductor le deja
  /// leer los que aceptó, migración 23). Sin pago: no puede leer `pagos`.
  factory Servicio.fromRow(Map<String, dynamic> row) {
    return Servicio(
      id: row['id'].toString(),
      estado: row['estado']?.toString(),
      tipoServicio: row['tipo_servicio']?.toString(),
      fechaHoraRecojo: _fecha(row['fecha_hora_recojo']),
      tipoVehiculo: row['tipo_vehiculo']?.toString(),
      origen: Parada(
        direccion: row['origen_direccion']?.toString(),
        lat: _toDouble(row['origen_lat']),
        lng: _toDouble(row['origen_lng']),
      ),
      destino: Parada(
        direccion: row['destino_direccion']?.toString(),
        lat: _toDouble(row['destino_lat']),
        lng: _toDouble(row['destino_lng']),
      ),
    );
  }

  final String id;

  /// `asignado`, `en_camino`, `llego`, `en_curso`, `finalizado` o
  /// `cancelado` (ver StatusBadge).
  final String? estado;

  /// `punto_a_punto`, `hacia_aeropuerto` o `desde_aeropuerto`.
  final String? tipoServicio;

  /// Hora del recojo (puede ser un servicio programado para otro día).
  final DateTime? fechaHoraRecojo;

  /// Cuándo se finalizó o se canceló (solo en el historial).
  final DateTime? terminadoEn;

  /// `auto`, `camioneta`, `van` o `coaster`.
  final String? tipoVehiculo;
  final Parada? origen;
  final Parada? destino;

  /// Lo que recibe el conductor (80 %); en un cancelado, el cargo por
  /// anulación o 0. Solo llega del backend (historial).
  final double? pagoConductor;

  /// `efectivo`, `yape`, `plin`, `tarjeta` o `credito_corporativo`.
  final String? medioPago;

  /// Lo que pagó el cliente, la comisión de la empresa (20 %) y los peajes o
  /// parqueos que se le devuelven completos. Solo en Ingresos del día.
  final double? tarifa;
  final double? comision;
  final double? reembolsos;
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

/// Distancia y tiempo de manejo de un tramo (Google Maps en el backend, sin
/// tráfico en tiempo real).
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

// Fecha ISO de Postgres/backend, en la hora del celular.
DateTime? _fecha(Object? value) =>
    value == null ? null : DateTime.tryParse(value.toString())?.toLocal();

// `{asignado_en: "...", llego_en: null, ...}` → `{asignado: fecha}` (sin
// los pasos que no ocurrieron).
Map<String, DateTime> _tiempos(Object? map) {
  final tiempos = <String, DateTime>{};
  if (map is! Map) return tiempos;
  for (final MapEntry(:key, :value) in map.entries) {
    final clave = key.toString();
    final fecha = _fecha(value);
    if (fecha != null && clave.endsWith('_en')) {
      tiempos[clave.substring(0, clave.length - 3)] = fecha;
    }
  }
  return tiempos;
}

/// Servicio asignado al conductor, tal como lo devuelve
/// `GET /conductor/servicios/:id`. A diferencia de [Servicio] (lista), trae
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
    this.tiempos = const {},
    this.motivoCancelacion,
  });

  factory ServicioDetalle.fromMap(Map<String, dynamic> map) {
    final pago = map['pago'];
    return ServicioDetalle(
      id: map['id'].toString(),
      estado: map['estado']?.toString() ?? '',
      siguienteEstado: map['siguiente_estado']?.toString(),
      tipoServicio: map['tipo_servicio']?.toString(),
      fechaHoraRecojo: _fecha(map['fecha_hora']),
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
      tiempos: _tiempos(map['tiempos']),
      motivoCancelacion: map['motivo_cancelacion']?.toString(),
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

  /// Cuándo pasó a cada estado, por estado (`asignado`, `en_camino`, `llego`,
  /// `en_curso`, `finalizado`, `cancelado`). Vacío si el backend no lo manda.
  final Map<String, DateTime> tiempos;

  /// Por qué lo canceló la central (solo si está `cancelado`).
  final String? motivoCancelacion;

  /// Ya terminó: el detalle es de solo lectura (historial).
  bool get terminado => estado == 'finalizado' || estado == 'cancelado';

  /// Ya llegó al recojo: la navegación pasa a apuntar al destino.
  bool get haciaDestino => estado == 'en_curso';
}
