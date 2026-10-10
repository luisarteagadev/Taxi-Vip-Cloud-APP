import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:taxivip_driver/core/theme/app_colors.dart';
import 'package:taxivip_driver/core/theme/app_spacing.dart';

/// Respaldo de `RouteMap` sin `GOOGLE_MAPS_API_KEY`: conductor, origen y
/// destino en un mapa de OpenStreetMap, encuadrados, sin trazo de ruta.
class OsmRouteMap extends StatelessWidget {
  const OsmRouteMap({this.conductor, this.origen, this.destino, super.key});

  static const _lima = LatLng(-12.0464, -77.0428);

  /// Posición actual del conductor (null mientras se obtiene o sin GPS).
  final LatLng? conductor;
  final LatLng? origen;
  final LatLng? destino;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final dark = Theme.of(context).brightness == Brightness.dark;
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
          // De noche el mapa no puede ser una lámina blanca.
          tileBuilder: dark ? darkModeTileBuilder : null,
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
                      color: AppColors.plateInk,
                      shape: BoxShape.circle,
                      border: Border.all(color: AppColors.plate, width: 4),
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
                    color: AppColors.plate,
                    shape: BoxShape.circle,
                    border: Border.all(color: AppColors.plateInk, width: 2),
                    boxShadow: AppShadows.floating,
                  ),
                  child: const Icon(
                    Icons.local_taxi_rounded,
                    size: 18,
                    color: AppColors.plateInk,
                  ),
                ),
              ),
          ],
        ),
      ],
    );
  }
}
