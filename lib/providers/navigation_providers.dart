import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:geolocator/geolocator.dart';
import 'package:taxivip_driver/core/config/env.dart';
import 'package:taxivip_driver/data/sources/google_places_api.dart';
import 'package:taxivip_driver/data/sources/photon_place_search.dart';
import 'package:taxivip_driver/data/sources/place_search.dart';
import 'package:taxivip_driver/services/navigation_launcher.dart';

/// Google Places si hay `GOOGLE_MAPS_API_KEY`; si no, Photon (OpenStreetMap,
/// gratuito y sin key).
final placeSearchProvider = Provider<PlaceSearch>((ref) {
  if (Env.googleMapsApiKey.isNotEmpty) {
    return GooglePlacesApi(apiKey: Env.googleMapsApiKey);
  }
  return PhotonPlaceSearch();
});

final navigationLauncherProvider = Provider<NavigationLauncher>((ref) {
  return const NavigationLauncher();
});

/// Motivo por el que no se pudo obtener la ubicación del conductor.
enum LocationIssue {
  serviceDisabled,
  permissionDenied,
  permissionDeniedForever,
}

class LocationUnavailable implements Exception {
  const LocationUnavailable(this.issue);

  final LocationIssue issue;
}

/// Posición actual del conductor. Pide el permiso en primer plano si hace
/// falta; lanza [LocationUnavailable] si no se puede obtener.
Future<Position> getDriverPosition() async {
  if (!await Geolocator.isLocationServiceEnabled()) {
    throw const LocationUnavailable(LocationIssue.serviceDisabled);
  }

  var permission = await Geolocator.checkPermission();
  if (permission == LocationPermission.denied) {
    permission = await Geolocator.requestPermission();
  }
  if (permission == LocationPermission.deniedForever) {
    throw const LocationUnavailable(LocationIssue.permissionDeniedForever);
  }
  if (permission == LocationPermission.denied) {
    throw const LocationUnavailable(LocationIssue.permissionDenied);
  }

  return Geolocator.getCurrentPosition(
    locationSettings: const LocationSettings(accuracy: LocationAccuracy.high),
  );
}

/// Posición actual del conductor para el mapa. Se invalida para refrescar.
final FutureProvider<Position> currentPositionProvider =
    FutureProvider.autoDispose<Position>((ref) => getDriverPosition());
