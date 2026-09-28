import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart';
import 'package:geolocator/geolocator.dart';
import 'package:taxivip_driver/data/models/servicio.dart';
import 'package:taxivip_driver/providers/navigation_providers.dart';
import 'package:taxivip_driver/services/backend_api.dart';
import 'package:taxivip_driver/services/supabase_client.dart';

/// Bolsa abierta: servicios `confirmado` que cualquier conductor activo puede
/// tomar, del recojo más próximo al más lejano. Se invalida para refrescar.
///
/// Se leen por el backend (`GET /conductor/bolsa`) y no con un `select` a
/// `servicios`: la RLS del conductor solo le deja leer servicios con una
/// asignación suya, y el backend además oculta los datos del pasajero y la
/// tarifa del cliente.
final FutureProvider<List<Servicio>> serviciosDisponiblesProvider =
    FutureProvider.autoDispose<List<Servicio>>((ref) async {
      // Con la posición, el backend agrega tiempo y km hasta cada recojo.
      // Sin GPS o permiso, la bolsa se pide igual (sin esa estimación).
      Position? posicion;
      try {
        posicion = await ref.watch(currentPositionProvider.future);
      } on Object catch (error) {
        debugPrint('Sin posición para la bolsa: $error');
      }

      final rows = await ref
          .watch(backendApiProvider)
          .bolsa(lat: posicion?.latitude, lng: posicion?.longitude);
      return rows.map(Servicio.fromMap).toList();
    });

/// Posición del conductor y estimación de tiempo/km para un servicio.
typedef EstimacionServicio = ({Position? posicion, Estimacion estimacion});

/// Para la ventana del servicio. Si no hay GPS o permiso, igual trae el tramo
/// recojo → destino (sin posición no se puede calcular el tramo al recojo).
final FutureProviderFamily<EstimacionServicio, String>
estimacionServicioProvider = FutureProvider.autoDispose
    .family<EstimacionServicio, String>((ref, servicioId) async {
      // La misma posición con la que se pidió la bolsa: así el tramo al
      // recojo coincide con el de la tarjeta de la lista.
      Position? posicion;
      try {
        posicion = await ref.watch(currentPositionProvider.future);
      } on Object catch (error) {
        debugPrint('Sin posición para la estimación: $error');
      }

      final data = await ref
          .watch(backendApiProvider)
          .estimacion(
            servicioId,
            lat: posicion?.latitude,
            lng: posicion?.longitude,
          );
      return (posicion: posicion, estimacion: Estimacion.fromMap(data));
    });

/// Estados de un servicio tomado que todavía no terminó.
const estadosServicioActivo = ['asignado', 'en_camino', 'llego', 'en_curso'];

/// Servicio tomado y en curso, para el aviso de la lista de Servicios.
typedef ServicioActivo = ({
  String id,
  String estado,
  DateTime? fechaHoraRecojo,
  String? origenDireccion,
});

/// Servicios que el conductor tomó y no terminaron, del recojo más próximo
/// al más lejano. Se leen directo de Supabase: la RLS de la migración 23 le
/// deja leer sus asignaciones y los servicios que aceptó.
final FutureProvider<List<ServicioActivo>> misServiciosActivosProvider =
    FutureProvider.autoDispose<List<ServicioActivo>>((ref) async {
      final rows = await ref
          .watch(supabaseClientProvider)
          .from('asignaciones')
          .select(
            'servicios!inner(id, estado, fecha_hora_recojo, origen_direccion)',
          )
          .eq('estado', 'aceptado')
          .inFilter('servicios.estado', estadosServicioActivo);

      final activos = [
        for (final row in rows)
          if (row['servicios'] case final Map<String, dynamic> s)
            (
              id: s['id'].toString(),
              estado: s['estado'].toString(),
              fechaHoraRecojo: DateTime.tryParse(
                s['fecha_hora_recojo']?.toString() ?? '',
              )?.toLocal(),
              origenDireccion: s['origen_direccion']?.toString(),
            ),
      ];
      return activos..sort(
        (a, b) => (a.fechaHoraRecojo ?? DateTime(9999)).compareTo(
          b.fechaHoraRecojo ?? DateTime(9999),
        ),
      );
    });

/// Detalle de un servicio tomado (pasajero, pago, siguiente paso).
final FutureProviderFamily<ServicioDetalle, String> servicioDetalleProvider =
    FutureProvider.autoDispose.family<ServicioDetalle, String>((
      ref,
      servicioId,
    ) async {
      final data = await ref
          .watch(backendApiProvider)
          .detalleServicio(servicioId);
      return ServicioDetalle.fromMap(data);
    });
