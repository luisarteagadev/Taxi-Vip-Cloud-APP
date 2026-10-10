import 'package:dio/dio.dart';
import 'package:latlong2/latlong.dart';

/// Ruta de manejo por calles con Routes API (`computeRoutes`), solo para
/// dibujarla en el mapa: el tiempo y los km que se muestran siguen viniendo
/// del backend (`/estimacion`).
class GoogleRoutesApi {
  GoogleRoutesApi({required String apiKey, Dio? dio})
    : _dio =
          dio ??
          Dio(
            BaseOptions(
              baseUrl: 'https://routes.googleapis.com/',
              headers: {
                'X-Goog-Api-Key': apiKey,
                // Solo el trazo de cada tramo: menos campos, más barato.
                'X-Goog-FieldMask': 'routes.legs.polyline.encodedPolyline',
              },
            ),
          );

  final Dio _dio;

  /// Trazo de cada tramo de [origen] a [destino] pasando por [paradas], en
  /// orden (un tramo más que paradas). Vacío si Google no encontró ruta.
  Future<List<List<LatLng>>> tramos({
    required LatLng origen,
    required LatLng destino,
    List<LatLng> paradas = const [],
  }) async {
    final response = await _dio.post<Map<String, dynamic>>(
      'directions/v2:computeRoutes',
      data: {
        'origin': _waypoint(origen),
        'destination': _waypoint(destino),
        'intermediates': [for (final p in paradas) _waypoint(p)],
        'travelMode': 'DRIVE',
        // Sin tráfico (tarifa Essentials): alcanza para dibujar el camino.
        'routingPreference': 'TRAFFIC_UNAWARE',
        'languageCode': 'es',
        'regionCode': 'pe',
      },
    );

    final routes = response.data?['routes'] as List<dynamic>? ?? [];
    if (routes.isEmpty) return const [];
    final legs =
        (routes.first as Map<String, dynamic>)['legs'] as List<dynamic>? ?? [];
    return [
      for (final leg in legs.cast<Map<String, dynamic>>())
        _decode(
          (leg['polyline'] as Map<String, dynamic>?)?['encodedPolyline']
                  as String? ??
              '',
        ),
    ];
  }

  static Map<String, dynamic> _waypoint(LatLng p) => {
    'location': {
      'latLng': {'latitude': p.latitude, 'longitude': p.longitude},
    },
  };

  /// Decodifica el formato "Encoded Polyline" de Google (precisión 1e-5).
  static List<LatLng> _decode(String encoded) {
    final points = <LatLng>[];
    var index = 0;
    var lat = 0;
    var lng = 0;

    int next() {
      var result = 0;
      var shift = 0;
      int b;
      do {
        b = encoded.codeUnitAt(index++) - 63;
        result |= (b & 0x1f) << shift;
        shift += 5;
      } while (b >= 0x20);
      return (result & 1) != 0 ? ~(result >> 1) : result >> 1;
    }

    while (index < encoded.length) {
      lat += next();
      lng += next();
      points.add(LatLng(lat / 1e5, lng / 1e5));
    }
    return points;
  }
}
