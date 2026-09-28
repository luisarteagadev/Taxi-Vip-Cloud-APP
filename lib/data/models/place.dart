/// Sugerencia de dirección devuelta por el autocompletado.
class PlaceSuggestion {
  const PlaceSuggestion({
    required this.id,
    required this.mainText,
    required this.secondaryText,
    this.place,
  });

  /// Identificador del proveedor (p.ej. `placeId` de Google).
  final String id;
  final String mainText;
  final String secondaryText;

  /// Lugar ya resuelto cuando el proveedor devuelve coordenadas en el mismo
  /// autocompletado (Photon). `null` si hace falta pedir el detalle (Google).
  final Place? place;
}

/// Lugar concreto con coordenadas, listo para marcar en el mapa y navegar.
class Place {
  const Place({
    required this.name,
    required this.address,
    required this.lat,
    required this.lng,
  });

  final String name;
  final String address;
  final double lat;
  final double lng;
}
