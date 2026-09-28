import 'package:taxivip_driver/data/models/place.dart';

/// Búsqueda de direcciones, independiente del proveedor (Google Places o
/// Photon/OpenStreetMap).
abstract interface class PlaceSearch {
  /// Sugerencias para [input], priorizando las cercanas a
  /// ([nearLat], [nearLng]) cuando se conoce la posición del conductor.
  Future<List<PlaceSuggestion>> autocomplete(
    String input, {
    double? nearLat,
    double? nearLng,
  });

  /// Coordenadas y dirección completa de una sugerencia.
  Future<Place> resolve(PlaceSuggestion suggestion);
}
