import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart';
import 'package:geolocator/geolocator.dart';
import 'package:latlong2/latlong.dart';
import 'package:taxivip_driver/data/models/servicio.dart';
import 'package:taxivip_driver/providers/navigation_providers.dart';
import 'package:taxivip_driver/services/backend_api.dart';
import 'package:taxivip_driver/services/supabase_client.dart';

/// Posición del conductor y estimación de tiempo/km para un servicio.
typedef EstimacionServicio = ({Position? posicion, Estimacion estimacion});

/// Para la ventana del servicio. Si no hay GPS o permiso, igual trae el tramo
/// recojo → destino (sin posición no se puede calcular el tramo al recojo).
final FutureProviderFamily<EstimacionServicio, String>
estimacionServicioProvider = FutureProvider.autoDispose
    .family<EstimacionServicio, String>((ref, servicioId) async {
      // La misma posición que usa la lista: así el tramo al recojo coincide
      // con la distancia de la tarjeta.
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

/// Puntos de un servicio en el mapa. `haciaDestino`: ya recogió al pasajero.
typedef PuntosRuta = ({
  LatLng? conductor,
  LatLng? origen,
  LatLng? destino,
  bool haciaDestino,
});

/// Trazo por calles para el mapa del servicio, un tramo por lista:
/// - antes del recojo: conductor → recojo y recojo → destino;
/// - en viaje: conductor → destino;
/// - sin posición del conductor (o terminado): recojo → destino.
///
/// Vacío sin API key o con menos de dos puntos. Se pide una vez por
/// combinación de puntos: la posición solo cambia al refrescar.
final FutureProviderFamily<List<List<LatLng>>, PuntosRuta>
rutaServicioProvider = FutureProvider.autoDispose
    .family<List<List<LatLng>>, PuntosRuta>((ref, puntos) async {
      final api = ref.watch(googleRoutesApiProvider);
      final (:conductor, :origen, :destino, :haciaDestino) = puntos;
      if (api == null || destino == null) return const [];

      if (conductor != null && haciaDestino) {
        return api.tramos(origen: conductor, destino: destino);
      }
      if (conductor != null && origen != null) {
        return api.tramos(
          origen: conductor,
          paradas: [origen],
          destino: destino,
        );
      }
      if (origen != null) return api.tramos(origen: origen, destino: destino);
      return const [];
    });

/// Estados de un servicio asignado que todavía no terminó.
const estadosServicioActivo = ['asignado', 'en_camino', 'llego', 'en_curso'];

/// Servicios asignados al conductor que no terminaron, del recojo más
/// próximo al más lejano. Son los que aceptó (la oferta le llega a la app,
/// ver `misOfertasProvider`); si la central lo reasigna, su asignación pasa
/// a `expirado` y deja de aparecer. Se leen directo de Supabase: la RLS de la
/// migración 23 le deja leer sus asignaciones y esos servicios.
final FutureProvider<List<Servicio>> misServiciosProvider =
    FutureProvider.autoDispose<List<Servicio>>((ref) async {
      final rows = await ref
          .watch(supabaseClientProvider)
          .from('asignaciones')
          .select(
            'servicios!inner(id, estado, tipo_servicio, tipo_vehiculo, '
            'fecha_hora_recojo, origen_direccion, origen_lat, origen_lng, '
            'destino_direccion, destino_lat, destino_lng)',
          )
          .eq('estado', 'aceptado')
          .inFilter('servicios.estado', estadosServicioActivo);

      final servicios = [
        for (final row in rows)
          if (row['servicios'] case final Map<String, dynamic> s)
            Servicio.fromRow(s),
      ];
      return servicios..sort(
        (a, b) => (a.fechaHoraRecojo ?? DateTime(9999)).compareTo(
          b.fechaHoraRecojo ?? DateTime(9999),
        ),
      );
    });

/// Detalle de un servicio asignado (pasajero, pago, siguiente paso).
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
