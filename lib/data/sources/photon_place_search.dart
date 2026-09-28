import 'package:dio/dio.dart';
import 'package:taxivip_driver/data/models/place.dart';
import 'package:taxivip_driver/data/sources/place_search.dart';

/// Búsqueda gratuita sobre datos de OpenStreetMap con Photon (Komoot).
///
/// No requiere API key. El servidor público es de uso justo, así que sirve
/// para desarrollo y pruebas; en producción conviene Google Places o un
/// Photon propio.
class PhotonPlaceSearch implements PlaceSearch {
  PhotonPlaceSearch({Dio? dio})
    : _dio =
          dio ??
          Dio(
            BaseOptions(
              baseUrl: 'https://photon.komoot.io/',
              // El servidor público responde 403 al User-Agent genérico de
              // Dart; exige que cada app se identifique.
              headers: {
                'User-Agent': 'TaxiVipDriver/1.0 (pe.taxivip.taxivipDriver)',
              },
            ),
          );

  final Dio _dio;

  /// Recuadro de Perú (minLon, minLat, maxLon, maxLat).
  static const _peruBbox = '-81.4,-18.4,-68.6,-0.03';

  @override
  Future<List<PlaceSuggestion>> autocomplete(
    String input, {
    double? nearLat,
    double? nearLng,
  }) async {
    final response = await _dio.get<Map<String, dynamic>>(
      'api/',
      queryParameters: {
        'q': input,
        'limit': 8,
        'bbox': _peruBbox,
        if (nearLat != null && nearLng != null) ...{
          'lat': nearLat,
          'lon': nearLng,
        },
      },
    );

    final features = response.data?['features'] as List<dynamic>? ?? [];
    return features
        .cast<Map<String, dynamic>>()
        .map(_toSuggestion)
        .nonNulls
        .toList();
  }

  @override
  Future<Place> resolve(PlaceSuggestion suggestion) async => suggestion.place!;

  static PlaceSuggestion? _toSuggestion(Map<String, dynamic> feature) {
    final props = feature['properties'] as Map<String, dynamic>? ?? {};
    final coords =
        (feature['geometry'] as Map<String, dynamic>?)?['coordinates']
            as List<dynamic>?;
    if (coords == null || coords.length < 2) return null;

    final street = [
      props['street'],
      props['housenumber'],
    ].whereType<String>().join(' ');
    final name = props['name'] as String? ?? street;
    if (name.isEmpty) return null;

    final secondary = <String>{
      if (street.isNotEmpty && street != name) street,
      ...[
        props['district'],
        props['city'],
        props['state'],
      ].whereType<String>(),
    }.join(', ');

    return PlaceSuggestion(
      id: '${props['osm_type']}${props['osm_id']}',
      mainText: name,
      secondaryText: secondary,
      place: Place(
        name: name,
        address: secondary.isEmpty ? name : '$name, $secondary',
        lat: (coords[1] as num).toDouble(),
        lng: (coords[0] as num).toDouble(),
      ),
    );
  }
}
