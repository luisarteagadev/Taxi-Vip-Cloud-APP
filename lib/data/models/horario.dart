/// Horario del día del conductor, tal como lo devuelve `GET /conductor/horario`
/// (migración 42 del backend). Elige uno una vez al día: un turno estándar o
/// uno personalizado. Otro cambio ese día lo aprueba la central.
class HorarioHoy {
  const HorarioHoy({
    required this.turnos,
    required this.eligioHoy,
    required this.habilitado,
    required this.estado,
    this.actual,
    this.pendiente,
    this.ultimaRespuesta,
    this.ubicacionActualizadaEn,
  });

  factory HorarioHoy.fromMap(Map<String, dynamic> map) => HorarioHoy(
    actual: map['actual'] is Map
        ? HorarioElegido.fromMap(
            Map<String, dynamic>.from(map['actual'] as Map),
          )
        : null,
    turnos: [
      for (final t in (map['turnos'] as List?) ?? const [])
        if (t is Map) TurnoEstandar.fromMap(Map<String, dynamic>.from(t)),
    ],
    eligioHoy: map['eligio_hoy'] == true,
    pendiente: map['pendiente'] is Map
        ? PedidoHorario.fromMap(
            Map<String, dynamic>.from(map['pendiente'] as Map),
          )
        : null,
    ultimaRespuesta: map['ultima_respuesta'] is Map
        ? PedidoHorario.fromMap(
            Map<String, dynamic>.from(map['ultima_respuesta'] as Map),
          )
        : null,
    habilitado: map['habilitado'] != false,
    estado: map['estado']?.toString() ?? 'fuera_de_horario',
    ubicacionActualizadaEn: map['ubicacion_actualizada_en'] == null
        ? null
        : DateTime.tryParse(
            map['ubicacion_actualizada_en'].toString(),
          )?.toLocal(),
  );

  /// Su horario vigente; null si la central aún no le asignó ninguno.
  final HorarioElegido? actual;

  /// Turnos estándar para elegir.
  final List<TurnoEstandar> turnos;

  /// Ya eligió hoy: otro cambio necesita aprobación.
  final bool eligioHoy;

  /// Pedido de cambio esperando a la central.
  final PedidoHorario? pendiente;

  /// Lo último que respondió la central hoy (aprobado o rechazado).
  final PedidoHorario? ultimaRespuesta;

  final bool habilitado;

  /// `disponible`, `ocupado` o `fuera_de_horario` (lo calcula el backend).
  final String estado;

  /// Cuándo llegó su última ubicación al sistema.
  final DateTime? ubicacionActualizadaEn;
}

/// Un horario: el de un turno estándar ([turno] y [turnoNombre]) o uno
/// personalizado (sin turno). Horas "HH:MM" en hora de Lima; si [fin] es
/// menor que [inicio], cruza la medianoche.
class HorarioElegido {
  const HorarioElegido({
    required this.inicio,
    required this.fin,
    this.turno,
    this.turnoNombre,
  });

  factory HorarioElegido.fromMap(Map<String, dynamic> map) => HorarioElegido(
    turno: (map['turno'] as num?)?.toInt(),
    turnoNombre: map['turno_nombre']?.toString(),
    inicio: map['hora_inicio']?.toString() ?? '',
    fin: map['hora_fin']?.toString() ?? '',
  );

  final int? turno;
  final String? turnoNombre;
  final String inicio;
  final String fin;

  bool get personalizado => turno == null;

  /// "Día · 05:00 – 19:00" o "Personalizado · 08:00 – 16:00".
  /// Inicio igual al fin: 24 horas (solo lo pone la central).
  String get texto => inicio == fin
      ? '${turnoNombre ?? 'Personalizado'} · 24 horas'
      : '${turnoNombre ?? 'Personalizado'} · $inicio – $fin'
            '${fin.compareTo(inicio) < 0 ? ' (del día siguiente)' : ''}';
}

class TurnoEstandar {
  const TurnoEstandar({
    required this.id,
    required this.nombre,
    required this.inicio,
    required this.fin,
  });

  factory TurnoEstandar.fromMap(Map<String, dynamic> map) => TurnoEstandar(
    id: (map['id'] as num).toInt(),
    nombre: map['nombre']?.toString() ?? 'Turno',
    inicio: map['hora_inicio']?.toString() ?? '',
    fin: map['hora_fin']?.toString() ?? '',
  );

  final int id;
  final String nombre;
  final String inicio;
  final String fin;
}

/// Pedido de cambio (o la elección del día) registrado en el backend.
class PedidoHorario extends HorarioElegido {
  const PedidoHorario({
    required super.inicio,
    required super.fin,
    required this.estado,
    super.turno,
    super.turnoNombre,
    this.motivo,
    this.comentario,
  });

  factory PedidoHorario.fromMap(Map<String, dynamic> map) => PedidoHorario(
    turno: (map['turno'] as num?)?.toInt(),
    turnoNombre: map['turno_nombre']?.toString(),
    inicio: map['hora_inicio']?.toString() ?? '',
    fin: map['hora_fin']?.toString() ?? '',
    estado: map['estado']?.toString() ?? '',
    motivo: map['motivo']?.toString(),
    comentario: map['comentario']?.toString(),
  );

  /// `pendiente`, `aprobado`, `rechazado`...
  final String estado;
  final String? motivo;

  /// Lo que respondió la central al rechazarlo.
  final String? comentario;
}
