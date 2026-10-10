import 'dart:async';
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_navigation_flutter/google_navigation_flutter.dart' as gm;
import 'package:latlong2/latlong.dart';
import 'package:taxivip_driver/core/config/env.dart';
import 'package:taxivip_driver/core/theme/app_colors.dart';
import 'package:taxivip_driver/presentation/widgets/map_style.dart';
import 'package:taxivip_driver/presentation/widgets/osm_route_map.dart';
import 'package:taxivip_driver/providers/servicios_providers.dart';

/// Conductor, recojo y destino de un servicio en Google Maps, con la ruta
/// por calles (Routes API) y encuadrados. Cualquiera de los tres puede faltar.
/// Sin `GOOGLE_MAPS_API_KEY` cae a [OsmRouteMap] (sin trazo de ruta).
///
/// Usa el mapa del plugin del Navigation SDK (no google_maps_flutter): el
/// SDK de navegación ya trae su Maps SDK y los dos no pueden convivir.
class RouteMap extends ConsumerStatefulWidget {
  const RouteMap({
    this.conductor,
    this.origen,
    this.destino,
    this.haciaDestino = false,
    super.key,
  });

  static const _lima = LatLng(-12.0464, -77.0428);

  /// Posición actual del conductor (null mientras se obtiene, sin GPS o si
  /// el servicio ya terminó). Se muestra con el punto azul de Google.
  final LatLng? conductor;
  final LatLng? origen;
  final LatLng? destino;

  /// Ya recogió al pasajero: la ruta va del conductor al destino.
  final bool haciaDestino;

  /// Punto a partir de lat/lng opcionales (null si falta alguno).
  static LatLng? point(double? lat, double? lng) =>
      lat == null || lng == null ? null : LatLng(lat, lng);

  @override
  ConsumerState<RouteMap> createState() => _RouteMapState();
}

class _RouteMapState extends ConsumerState<RouteMap> {
  /// Ícono del recojo (cuadro ámbar con filo de tinta), registrado una vez.
  static Future<gm.ImageDescriptor>? _iconoRecojo;

  gm.GoogleMapViewController? _controller;
  bool? _estiloOscuro;

  PuntosRuta get _puntos => (
    conductor: widget.conductor,
    origen: widget.origen,
    destino: widget.destino,
    haciaDestino: widget.haciaDestino,
  );

  @override
  void didUpdateWidget(RouteMap oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.conductor != widget.conductor ||
        oldWidget.origen != widget.origen ||
        oldWidget.destino != widget.destino ||
        oldWidget.haciaDestino != widget.haciaDestino) {
      unawaited(_dibujar());
    }
  }

  static gm.LatLng _gm(LatLng p) =>
      gm.LatLng(latitude: p.latitude, longitude: p.longitude);

  /// Todos los puntos visibles: paradas, conductor y el trazo de la ruta.
  List<LatLng> _visibles(List<List<LatLng>> tramos) => [
    ?widget.conductor,
    ?widget.origen,
    ?widget.destino,
    for (final tramo in tramos) ...tramo,
  ];

  static Future<gm.ImageDescriptor> _crearIconoRecojo(double ratio) async {
    const lado = 22.0;
    final recorder = ui.PictureRecorder();
    final canvas = Canvas(recorder)..scale(ratio);
    const rect = Rect.fromLTWH(0, 0, lado, lado);
    canvas
      ..drawRRect(
        RRect.fromRectAndRadius(rect, const Radius.circular(4)),
        Paint()..color = AppColors.plateInk,
      )
      ..drawRRect(
        RRect.fromRectAndRadius(rect.deflate(3), const Radius.circular(2)),
        Paint()..color = AppColors.amberDark,
      );
    final image = await recorder.endRecording().toImage(
      (lado * ratio).round(),
      (lado * ratio).round(),
    );
    final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
    return gm.registerBitmapImage(
      bitmap: bytes!,
      imagePixelRatio: ratio,
      width: lado,
      height: lado,
    );
  }

  /// Vuelve a poner marcadores y ruta. El mapa del plugin no es declarativo:
  /// se borra todo y se agrega lo actual.
  Future<void> _dibujar() async {
    final controller = _controller;
    if (controller == null) return;
    final tramos = ref.read(rutaServicioProvider(_puntos)).value ?? const [];
    final ruta = context.palette.ruta;
    final ratio = MediaQuery.devicePixelRatioOf(context);
    try {
      final icono = await (_iconoRecojo ??= _crearIconoRecojo(ratio));
      await controller.clear();
      await controller.setMyLocationEnabled(widget.conductor != null);
      await controller.addMarkers([
        if (widget.origen != null)
          gm.MarkerOptions(
            position: _gm(widget.origen!),
            icon: icono,
            anchor: const gm.MarkerAnchor(u: 0.5, v: 0.5),
            infoWindow: const gm.InfoWindow(title: 'Recojo'),
          ),
        if (widget.destino != null)
          gm.MarkerOptions(
            position: _gm(widget.destino!),
            infoWindow: const gm.InfoWindow(title: 'Destino'),
          ),
      ]);
      await controller.addPolylines([
        for (final (i, tramo) in tramos.indexed)
          gm.PolylineOptions(
            points: [for (final p in tramo) _gm(p)],
            strokeWidth: 5 * ratio,
            zIndex: (tramos.length - i).toDouble(),
            // Con dos tramos, el segundo (recojo → destino) va punteado y
            // más claro: lo inmediato es llegar al recojo.
            strokeColor: i == 0 ? ruta : ruta.withValues(alpha: 0.6),
            strokePattern: i == 0
                ? null
                : const [
                    gm.DashPattern(length: 18),
                    gm.GapPattern(length: 10),
                  ],
          ),
      ]);
    } on Object catch (error) {
      // La vista se cerró antes de responder.
      debugPrint('No se pudo dibujar el mapa: $error');
      return;
    }
    await _encuadrar(tramos);
  }

  Future<void> _encuadrar(List<List<LatLng>> tramos) async {
    final controller = _controller;
    final puntos = _visibles(tramos);
    if (controller == null || puntos.isEmpty) return;

    final update = puntos.length == 1
        ? gm.CameraUpdate.newLatLngZoom(_gm(puntos.first), 15)
        : gm.CameraUpdate.newLatLngBounds(_bounds(puntos), padding: 48);
    try {
      await controller.animateCamera(update);
    } on Object catch (error) {
      // Android falla si el mapa aún no tiene tamaño; queda el centro inicial.
      debugPrint('No se pudo encuadrar el mapa: $error');
    }
  }

  Future<void> _aplicarEstilo(bool oscuro) async {
    if (_controller == null || _estiloOscuro == oscuro) return;
    _estiloOscuro = oscuro;
    try {
      await _controller!.setMapStyle(oscuro ? mapStyleDark : null);
    } on Object catch (_) {
      // La vista se cerró antes de responder.
    }
  }

  static gm.LatLngBounds _bounds(List<LatLng> puntos) {
    var south = puntos.first.latitude;
    var north = south;
    var west = puntos.first.longitude;
    var east = west;
    for (final p in puntos.skip(1)) {
      if (p.latitude < south) south = p.latitude;
      if (p.latitude > north) north = p.latitude;
      if (p.longitude < west) west = p.longitude;
      if (p.longitude > east) east = p.longitude;
    }
    return gm.LatLngBounds(
      southwest: gm.LatLng(latitude: south, longitude: west),
      northeast: gm.LatLng(latitude: north, longitude: east),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (Env.googleMapsApiKey.isEmpty) {
      return OsmRouteMap(
        conductor: widget.conductor,
        origen: widget.origen,
        destino: widget.destino,
      );
    }

    // La ruta es un extra: si falla, el mapa queda con los marcadores.
    ref
      ..watch(rutaServicioProvider(_puntos))
      ..listen(rutaServicioProvider(_puntos), (_, next) {
        if (next.hasValue) unawaited(_dibujar());
      });

    final oscuro = Theme.of(context).brightness == Brightness.dark;
    unawaited(_aplicarEstilo(oscuro));
    final inicio = _visibles(const []).firstOrNull;

    return gm.GoogleMapsMapView(
      initialCameraPosition: gm.CameraPosition(
        target: _gm(inicio ?? RouteMap._lima),
        zoom: inicio == null ? 11 : 15,
      ),
      onViewCreated: (controller) async {
        _controller = controller;
        try {
          await controller.settings.setMyLocationButtonEnabled(false);
        } on Object catch (_) {
          // La vista se cerró antes de responder.
        }
        await _aplicarEstilo(oscuro);
        await _dibujar();
      },
      // Dentro de listas y del bottom sheet el mapa se queda con el gesto.
      gestureRecognizers: const {
        Factory<OneSequenceGestureRecognizer>(EagerGestureRecognizer.new),
      },
      initialZoomControlsEnabled: false,
      initialMapToolbarEnabled: false,
      initialCompassEnabled: false,
      initialRotateGesturesEnabled: false,
      initialTiltGesturesEnabled: false,
    );
  }
}
