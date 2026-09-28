import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:taxivip_driver/core/theme/app_spacing.dart';

/// Conductor, origen y destino de un servicio en un mapa de OpenStreetMap,
/// encuadrados. Cualquiera de los tres puede faltar.
class RouteMap extends StatelessWidget {
  const RouteMap({this.conductor, this.origen, this.destino, super.key});

  static const _lima = LatLng(-12.0464, -77.0428);

  /// Posición actual del conductor (null mientras se obtiene o sin GPS).
  final LatLng? conductor;
  final LatLng? origen;
  final LatLng? destino;

  /// Punto a partir de lat/lng opcionales (null si falta alguno).
  static LatLng? point(double? lat, double? lng) =>
      lat == null || lng == null ? null : LatLng(lat, lng);

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final points = [?conductor, ?origen, ?destino];

    return FlutterMap(
      // Al llegar la posición del conductor se recrea para re-encuadrar.
      key: ValueKey(conductor != null),
      options: MapOptions(
        initialCenter: points.firstOrNull ?? _lima,
        initialZoom: points.isEmpty ? 11 : 15,
        initialCameraFit: points.length >= 2
            ? CameraFit.coordinates(
                coordinates: points,
                padding: const EdgeInsets.all(48),
              )
            : null,
        interactionOptions: const InteractionOptions(
          flags: InteractiveFlag.all & ~InteractiveFlag.rotate,
        ),
      ),
      children: [
        TileLayer(
          urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
          userAgentPackageName: 'pe.taxivip.taxivipDriver',
        ),
        MarkerLayer(
          markers: [
            if (origen != null)
              Marker(
                point: origen!,
                width: 32,
                height: 32,
                child: Center(
                  child: Container(
                    width: 18,
                    height: 18,
                    decoration: BoxDecoration(
                      color: Colors.white,
                      shape: BoxShape.circle,
                      border: Border.all(color: colorScheme.primary, width: 5),
                      boxShadow: AppShadows.floating,
                    ),
                  ),
                ),
              ),
            if (destino != null)
              Marker(
                point: destino!,
                width: 48,
                height: 48,
                alignment: Alignment.topCenter,
                child: Icon(
                  Icons.location_on_rounded,
                  size: 44,
                  color: colorScheme.error,
                  shadows: const [
                    Shadow(color: Color(0x33000000), blurRadius: 6),
                  ],
                ),
              ),
            if (conductor != null)
              Marker(
                point: conductor!,
                width: 36,
                height: 36,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: colorScheme.primary,
                    shape: BoxShape.circle,
                    border: Border.all(color: Colors.white, width: 2.5),
                    boxShadow: AppShadows.floating,
                  ),
                  child: Icon(
                    Icons.local_taxi_rounded,
                    size: 18,
                    color: colorScheme.onPrimary,
                  ),
                ),
              ),
          ],
        ),
      ],
    );
  }
}
