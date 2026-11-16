/// Ficha del conductor que inició sesión, para el Perfil y el menú lateral.
///
/// Junta lo operativo de `conductores` (turno, habilitado, calificación) con
/// sus datos personales, que desde la migración 17 viven en `usuarios`, el
/// horario de su turno (`turnos`) y su vehículo (`vehiculos`). Todo lo lee
/// con las políticas de solo lectura de la migración 23.
class ConductorPerfil {
  const ConductorPerfil({
    required this.id,
    this.nombres,
    this.apellidos,
    this.dni,
    this.telefono,
    this.correo,
    this.fotoUrl,
    this.turno,
    this.habilitado = true,
    this.calificacion,
    this.vehiculo,
  });

  factory ConductorPerfil.fromRow(Map<String, dynamic> row) {
    final usuario = _uno(row['usuarios']);
    final turno = _uno(row['turnos']);
    final vehiculo = _uno(row['vehiculos']);
    return ConductorPerfil(
      id: row['id'].toString(),
      nombres: _texto(usuario?['nombres']),
      apellidos: _texto(usuario?['apellidos']),
      dni: _texto(usuario?['dni']),
      telefono: _texto(usuario?['telefono']),
      correo: _texto(usuario?['correo']),
      fotoUrl: _texto(usuario?['foto_url']),
      // Un horario personalizado (de la central o elegido en la app)
      // reemplaza al de su turno.
      turno: row['hora_inicio'] != null && row['hora_fin'] != null
          ? Turno(
              nombre: 'Personalizado',
              inicio: _hora(row['hora_inicio']),
              fin: _hora(row['hora_fin']),
            )
          : turno == null
          ? null
          : Turno.fromMap(turno),
      habilitado: row['habilitado'] != false,
      calificacion: _toDouble(row['calificacion_promedio']),
      vehiculo: vehiculo == null ? null : VehiculoPerfil.fromMap(vehiculo),
    );
  }

  /// `conductores.id` (el de servicios y asignaciones, no el de la cuenta).
  final String id;
  final String? nombres;
  final String? apellidos;
  final String? dni;
  final String? telefono;
  final String? correo;
  final String? fotoUrl;
  final Turno? turno;

  /// `false` si la central lo inhabilitó: no le llegan servicios.
  final bool habilitado;
  final double? calificacion;
  final VehiculoPerfil? vehiculo;

  /// "Nombres Apellidos", o null si no hay ninguno.
  String? get nombreCompleto {
    final nombre = [?nombres, ?apellidos].join(' ').trim();
    return nombre.isEmpty ? null : nombre;
  }
}

/// Turno asignado y su horario (hora de Lima). Si [fin] es menor que
/// [inicio], el turno cruza la medianoche.
class Turno {
  const Turno({required this.nombre, this.inicio, this.fin});

  factory Turno.fromMap(Map<String, dynamic> map) => Turno(
    nombre: map['nombre']?.toString() ?? 'Turno',
    inicio: _hora(map['hora_inicio']),
    fin: _hora(map['hora_fin']),
  );

  final String nombre;

  /// 'HH:mm'.
  final String? inicio;
  final String? fin;

  /// "05:00 – 19:00", o null sin horario.
  String? get horario =>
      inicio == null || fin == null ? null : '$inicio – $fin';
}

class VehiculoPerfil {
  const VehiculoPerfil({
    this.placa,
    this.marca,
    this.modelo,
    this.anio,
    this.color,
    this.tipo,
    this.aireAcondicionado,
  });

  factory VehiculoPerfil.fromMap(Map<String, dynamic> map) => VehiculoPerfil(
    placa: _texto(map['placa']),
    marca: _texto(map['marca']),
    modelo: _texto(map['modelo']),
    anio: _toDouble(map['anio'])?.round(),
    color: _texto(map['color']),
    tipo: _texto(map['tipo']),
    aireAcondicionado: map['aire_acondicionado'] as bool?,
  );

  final String? placa;
  final String? marca;
  final String? modelo;
  final int? anio;
  final String? color;

  /// `auto`, `camioneta`, `van` o `coaster`.
  final String? tipo;
  final bool? aireAcondicionado;

  /// "Toyota Yaris 2020", o null si no hay datos.
  String? get descripcion {
    final texto = [?marca, ?modelo, ?anio?.toString()].join(' ').trim();
    return texto.isEmpty ? null : texto;
  }
}

// PostgREST devuelve un embed como objeto (relación a uno) o como lista
// (relación a muchos, p. ej. vehiculos): se toma el primero.
Map<String, dynamic>? _uno(Object? value) => switch (value) {
  final Map<String, dynamic> map => map,
  [final Map<String, dynamic> map, ...] => map,
  _ => null,
};

String? _texto(Object? value) {
  final texto = value?.toString().trim();
  return texto == null || texto.isEmpty ? null : texto;
}

// Postgres manda `time` como "05:00:00".
String? _hora(Object? value) {
  final texto = _texto(value);
  if (texto == null) return null;
  return texto.length >= 5 ? texto.substring(0, 5) : texto;
}

double? _toDouble(Object? value) =>
    value is num ? value.toDouble() : double.tryParse(value?.toString() ?? '');
