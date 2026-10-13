import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:taxivip_driver/data/models/servicio.dart';

/// Ingresos de hoy (hora de Lima): totales y los servicios que los forman,
/// del más reciente al más antiguo. Forma de `GET /conductor/ingresos`
/// (docs/INGRESOS.md).
typedef IngresosHoy = ({
  int servicios,
  double tarifaTotal,
  double comisionTotal,
  double netoTotal,
  double efectivoCobrado,
  List<Servicio> items,
});

/// Hay datos de ejemplo en lugar de los reales (la pantalla lo avisa).
const ingresosDeEjemplo = true;

// TODO(ingresos): reemplazar los datos de ejemplo por
// `GET /conductor/ingresos` cuando el backend la tenga (docs/INGRESOS.md):
// `IngresosHoy` sale de `resumen` y cada ítem con `Servicio.fromMap`.
final FutureProvider<IngresosHoy> ingresosHoyProvider =
    FutureProvider.autoDispose<IngresosHoy>((ref) async {
      await Future<void>.delayed(const Duration(milliseconds: 600));
      return _ejemplo(DateTime.now());
    });

IngresosHoy _ejemplo(DateTime ahora) {
  final hoy = DateTime(ahora.year, ahora.month, ahora.day);
  final items = [
    Servicio(
      id: 'ejemplo-4',
      estado: 'finalizado',
      tipoServicio: 'desde_aeropuerto',
      terminadoEn: hoy.add(const Duration(hours: 15, minutes: 40)),
      origen: const Parada(direccion: 'Aeropuerto Jorge Chávez, Callao'),
      destino: const Parada(direccion: 'Av. La Molina 1234, La Molina'),
      medioPago: 'credito_corporativo',
      tarifa: 85,
      comision: 17,
      pagoConductor: 68,
      reembolsos: 0,
    ),
    Servicio(
      id: 'ejemplo-3',
      estado: 'cancelado',
      tipoServicio: 'punto_a_punto',
      terminadoEn: hoy.add(const Duration(hours: 12, minutes: 5)),
      origen: const Parada(direccion: 'Jr. Los Pinos 210, Surquillo'),
      destino: const Parada(direccion: 'Centro Comercial Jockey Plaza'),
      medioPago: 'efectivo',
      tarifa: 10,
      comision: 2,
      pagoConductor: 8,
      reembolsos: 0,
    ),
    Servicio(
      id: 'ejemplo-2',
      estado: 'finalizado',
      tipoServicio: 'hacia_aeropuerto',
      terminadoEn: hoy.add(const Duration(hours: 10, minutes: 15)),
      origen: const Parada(direccion: 'Universidad ESAN, Surco'),
      destino: const Parada(direccion: 'Aeropuerto Jorge Chávez, Callao'),
      medioPago: 'efectivo',
      tarifa: 82,
      comision: 15,
      pagoConductor: 67,
      // Peaje de la Vía Expresa: se devuelve completo, sin comisión.
      reembolsos: 7,
    ),
    Servicio(
      id: 'ejemplo-1',
      estado: 'finalizado',
      tipoServicio: 'punto_a_punto',
      terminadoEn: hoy.add(const Duration(hours: 8, minutes: 20)),
      origen: const Parada(direccion: 'Av. Primavera 1050, San Borja'),
      destino: const Parada(direccion: 'Universidad ESAN, Surco'),
      medioPago: 'yape',
      tarifa: 25,
      comision: 5,
      pagoConductor: 20,
      reembolsos: 0,
    ),
  ];

  double suma(double? Function(Servicio s) campo) =>
      items.fold(0, (total, s) => total + (campo(s) ?? 0));

  return (
    servicios: items.where((s) => s.estado == 'finalizado').length,
    tarifaTotal: suma((s) => s.tarifa),
    comisionTotal: suma((s) => s.comision),
    netoTotal: suma((s) => s.pagoConductor),
    efectivoCobrado: suma((s) => s.medioPago == 'efectivo' ? s.tarifa : null),
    items: items,
  );
}
