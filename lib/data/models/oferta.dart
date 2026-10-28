import 'package:taxivip_driver/data/models/servicio.dart';

/// Oferta de un servicio que la central le hace al conductor
/// (`GET /conductor/ofertas`). Tiene unos minutos para aceptarla o
/// rechazarla; si no responde, pasa al siguiente conductor.
class Oferta {
  const Oferta({
    required this.asignacionId,
    required this.venceEn,
    required this.servicio,
  });

  factory Oferta.fromMap(Map<String, dynamic> map) => Oferta(
    asignacionId: map['asignacion_id'].toString(),
    venceEn:
        DateTime.tryParse(map['vence_en']?.toString() ?? '')?.toLocal() ??
        DateTime.now(),
    servicio: ServicioDetalle.fromMap(map),
  );

  /// Con este id se acepta o se rechaza.
  final String asignacionId;
  final DateTime venceEn;

  /// El servicio ofrecido, con lo que recibe el conductor.
  final ServicioDetalle servicio;
}
