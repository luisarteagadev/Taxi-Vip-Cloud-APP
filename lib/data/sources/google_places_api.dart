import 'dart:math';

import 'package:dio/dio.dart';
import 'package:taxivip_driver/data/models/place.dart';
import 'package:taxivip_driver/data/sources/place_search.dart';

/// Búsqueda con Places API (New): autocompletado y detalle de lugar.
///
/// Usa un `sessionToken` para que Google facture el autocompletado y el
/// detalle posterior como una sola sesión.
class GooglePlacesApi implements PlaceSearch {
  GooglePlacesApi({required String apiKey, Dio? dio})
    : _dio =
          dio ??
          Dio(
            BaseOptions(
              baseUrl: 'https://places.googleapis.com/v1/',
              headers: {'X-Goog-Api-Key': apiKey},
            ),
          );

  final Dio _dio;
  String _sessionToken = _newSessionToken();

  /// Radio del sesgo de búsqueda alrededor de la posición actual.
  static const double _biasRadiusMeters = 30000;

  @override
  Future<List<PlaceSuggestion>> autocomplete(
    String input, {
    double? nearLat,
    double? nearLng,
  }) async {
    final response = await _dio.post<Map<String, dynamic>>(
      'places:autocomplete',
      data: {
        'input': input,
        'sessionToken': _sessionToken,
        'languageCode': 'es',
        'includedRegionCodes': ['pe'],
        if (nearLat != null && nearLng != null)
          'locationBias': {
            'circle': {
              'center': {'latitude': nearLat, 'longitude': nearLng},
              'radius': _biasRadiusMeters,
            },
          },
      },
    );

    final suggestions = response.data?['suggestions'] as List<dynamic>? ?? [];
    return suggestions
        .cast<Map<String, dynamic>>()
        .where((s) => s.containsKey('placePrediction'))
        .map((s) => _toSuggestion(s['placePrediction'] as Map<String, dynamic>))
        .toList();
  }

  @override
  Future<Place> resolve(PlaceSuggestion suggestion) async {
    try {
      final response = await _dio.get<Map<String, dynamic>>(
        'places/${suggestion.id}',
        queryParameters: {'sessionToken': _sessionToken, 'languageCode': 'es'},
        options: Options(
          headers: {
            'X-Goog-FieldMask': 'displayName,formattedAddress,location',
          },
        ),
      );
      return _toPlace(response.data!);
    } finally {
      // Cada selección cierra la sesión de facturación.
      _sessionToken = _newSessionToken();
    }
  }

  static PlaceSuggestion _toSuggestion(Map<String, dynamic> prediction) {
    final format = prediction['structuredFormat'] as Map<String, dynamic>?;
    final fullText = _text(prediction['text']) ?? '';

    return PlaceSuggestion(
      id: prediction['placeId'] as String,
      mainText: _text(format?['mainText']) ?? fullText,
      secondaryText: _text(format?['secondaryText']) ?? '',
    );
  }

  static Place _toPlace(Map<String, dynamic> json) {
    final location = json['location'] as Map<String, dynamic>;

    return Place(
      name: _text(json['displayName']) ?? '',
      address: json['formattedAddress'] as String? ?? '',
      lat: (location['latitude'] as num).toDouble(),
      lng: (location['longitude'] as num).toDouble(),
    );
  }

  static String? _text(Object? value) =>
      (value as Map<String, dynamic>?)?['text'] as String?;

  static String _newSessionToken() {
    final random = Random.secure();
    return List.generate(
      16,
      (_) => random.nextInt(256).toRadixString(16).padLeft(2, '0'),
    ).join();
  }
}
