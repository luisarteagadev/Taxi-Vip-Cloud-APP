import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:taxivip_driver/data/models/servicio.dart';
import 'package:taxivip_driver/services/backend_api.dart';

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

/// `GET /conductor/ingresos`: el resumen de hoy y cada servicio (del más
/// reciente al más antiguo). Lo del conductor llega como `neto`.
final FutureProvider<IngresosHoy> ingresosHoyProvider =
    FutureProvider.autoDispose<IngresosHoy>((ref) async {
      final data = await ref.watch(backendApiProvider).ingresosHoy();
      final resumen = data['resumen'] is Map
          ? Map<String, dynamic>.from(data['resumen'] as Map)
          : const <String, dynamic>{};
      double numero(String clave) {
        final valor = resumen[clave];
        return valor is num ? valor.toDouble() : double.tryParse('$valor') ?? 0;
      }

      return (
        servicios: (resumen['servicios'] as num?)?.toInt() ?? 0,
        tarifaTotal: numero('tarifa_total'),
        comisionTotal: numero('comision_total'),
        netoTotal: numero('neto_total'),
        efectivoCobrado: numero('efectivo_cobrado'),
        items: [
          for (final item in (data['items'] as List?) ?? const [])
            if (item is Map) Servicio.fromMap(Map<String, dynamic>.from(item)),
        ],
      );
    });
