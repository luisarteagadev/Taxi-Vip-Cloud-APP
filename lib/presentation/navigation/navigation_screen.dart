import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:geolocator/geolocator.dart';
import 'package:latlong2/latlong.dart';
import 'package:taxivip_driver/core/theme/app_colors.dart';
import 'package:taxivip_driver/core/theme/app_spacing.dart';
import 'package:taxivip_driver/data/models/place.dart';
import 'package:taxivip_driver/presentation/widgets/ui/app_button.dart';
import 'package:taxivip_driver/presentation/widgets/ui/app_snackbar.dart';
import 'package:taxivip_driver/presentation/widgets/ui/drawer_page.dart';
import 'package:taxivip_driver/providers/navigation_providers.dart';
import 'package:taxivip_driver/services/navigation_launcher.dart';
import 'package:url_launcher/url_launcher.dart';

/// Mapa con buscador de direcciones y botón para iniciar la navegación en
/// Google Maps o Waze.
///
/// El mapa usa OpenStreetMap (`flutter_map`), gratuito y sin API key.
class NavigationScreen extends ConsumerStatefulWidget {
  const NavigationScreen({super.key});

  @override
  ConsumerState<NavigationScreen> createState() => _NavigationScreenState();
}

class _NavigationScreenState extends ConsumerState<NavigationScreen> {
  static const _lima = LatLng(-12.0464, -77.0428);
  static const _debounce = Duration(milliseconds: 350);

  final _searchController = TextEditingController();
  final _searchFocus = FocusNode();
  final _mapController = MapController();

  Timer? _debounceTimer;
  bool _mapReady = false;
  List<PlaceSuggestion> _suggestions = const [];
  bool _searching = false;
  String? _searchError;
  Place? _destination;
  late final AppLifecycleListener _lifecycleListener;

  @override
  void initState() {
    super.initState();
    // Las sugerencias solo se muestran mientras el buscador tiene el foco.
    _searchFocus.addListener(() => setState(() {}));
    // Al volver de los ajustes de GPS/permisos, reintenta la ubicación.
    _lifecycleListener = AppLifecycleListener(
      onResume: () {
        if (ref.read(currentPositionProvider).hasError) {
          ref.invalidate(currentPositionProvider);
        }
      },
    );
  }

  @override
  void dispose() {
    _lifecycleListener.dispose();
    _debounceTimer?.cancel();
    _searchController.dispose();
    _searchFocus.dispose();
    _mapController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final positionAsync = ref.watch(currentPositionProvider);
    final position = positionAsync.value;
    final myLocation = position == null
        ? null
        : LatLng(position.latitude, position.longitude);

    // Al obtener la primera posición, centra el mapa en el conductor.
    ref.listen(currentPositionProvider, (previous, next) {
      final pos = next.value;
      if (previous?.value == null && pos != null && _destination == null) {
        _moveCamera(LatLng(pos.latitude, pos.longitude), zoom: 15);
      }
    });

    return DrawerPage(
      title: 'Navegación',
      body: Stack(
        children: [
          FlutterMap(
            mapController: _mapController,
            options: MapOptions(
              initialCenter: myLocation ?? _lima,
              initialZoom: myLocation == null ? 12 : 15,
              interactionOptions: const InteractionOptions(
                flags: InteractiveFlag.all & ~InteractiveFlag.rotate,
              ),
              onMapReady: () => _mapReady = true,
              onTap: (_, _) => _searchFocus.unfocus(),
              onLongPress: (_, point) => _selectMapPoint(point),
            ),
            children: [
              TileLayer(
                urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                userAgentPackageName: 'pe.taxivip.taxivipDriver',
              ),
              MarkerLayer(
                markers: [
                  if (myLocation != null)
                    Marker(
                      point: myLocation,
                      width: 24,
                      height: 24,
                      child: const _MyLocationDot(),
                    ),
                  if (_destination != null)
                    Marker(
                      point: LatLng(_destination!.lat, _destination!.lng),
                      width: 48,
                      height: 48,
                      alignment: Alignment.topCenter,
                      child: Icon(
                        Icons.location_on,
                        size: 48,
                        color: Theme.of(context).colorScheme.error,
                      ),
                    ),
                ],
              ),
              RichAttributionWidget(
                alignment: AttributionAlignment.bottomLeft,
                attributions: [
                  TextSourceAttribution(
                    'OpenStreetMap contributors',
                    onTap: () => unawaited(
                      launchUrl(
                        Uri.parse('https://openstreetmap.org/copyright'),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
          Positioned(
            top: 12,
            left: 16,
            right: 16,
            child: Column(
              children: [
                _SearchBar(
                  controller: _searchController,
                  focusNode: _searchFocus,
                  searching: _searching,
                  onChanged: _onQueryChanged,
                  onClear: _clearSearch,
                ),
                if (_searchFocus.hasFocus &&
                    (_suggestions.isNotEmpty || _searchError != null))
                  _SuggestionsList(
                    suggestions: _suggestions,
                    error: _searchError,
                    onSelected: _selectSuggestion,
                  ),
                if (positionAsync.hasError && !_searchFocus.hasFocus)
                  _LocationBanner(
                    error: positionAsync.error!,
                    onRetry: () => ref.invalidate(currentPositionProvider),
                  ),
              ],
            ),
          ),
          Positioned(
            left: 16,
            right: 16,
            bottom: 16,
            child: SafeArea(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (myLocation != null)
                    FloatingActionButton.small(
                      heroTag: null,
                      tooltip: 'Mi ubicación',
                      onPressed: () => _moveCamera(myLocation, zoom: 16),
                      child: const Icon(Icons.my_location),
                    ),
                  if (_destination != null) ...[
                    const SizedBox(height: 12),
                    _DestinationCard(
                      destination: _destination!,
                      onClose: () => setState(() => _destination = null),
                      onNavigate: _startNavigation,
                    ),
                  ],
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  void _onQueryChanged(String query) {
    _debounceTimer?.cancel();
    if (query.trim().length < 3) {
      setState(() {
        _suggestions = const [];
        _searchError = null;
        _searching = false;
      });
      return;
    }
    _debounceTimer = Timer(_debounce, () => unawaited(_search(query.trim())));
  }

  Future<void> _search(String query) async {
    setState(() => _searching = true);
    final position = ref.read(currentPositionProvider).value;
    try {
      final results = await ref
          .read(placeSearchProvider)
          .autocomplete(
            query,
            nearLat: position?.latitude,
            nearLng: position?.longitude,
          );
      // Descarta respuestas de una búsqueda que ya no es la actual.
      if (!mounted || _searchController.text.trim() != query) return;
      setState(() {
        _suggestions = results;
        _searchError = results.isEmpty
            ? 'No se encontraron direcciones.'
            : null;
      });
    } on Exception {
      if (!mounted) return;
      setState(() {
        _suggestions = const [];
        _searchError = 'No se pudo buscar. Verifica tu conexión.';
      });
    } finally {
      if (mounted) setState(() => _searching = false);
    }
  }

  Future<void> _selectSuggestion(PlaceSuggestion suggestion) async {
    _searchFocus.unfocus();
    _searchController.text = suggestion.mainText;
    setState(() => _suggestions = const []);

    try {
      final place = await ref.read(placeSearchProvider).resolve(suggestion);
      if (!mounted) return;
      _setDestination(place);
    } on Exception {
      if (!mounted) return;
      _showSnackBar('No se pudo obtener la dirección. Intenta de nuevo.');
    }
  }

  void _selectMapPoint(LatLng point) {
    _searchFocus.unfocus();
    _searchController.clear();
    _setDestination(
      Place(
        name: 'Punto seleccionado',
        address:
            '${point.latitude.toStringAsFixed(5)}, '
            '${point.longitude.toStringAsFixed(5)}',
        lat: point.latitude,
        lng: point.longitude,
      ),
    );
  }

  void _setDestination(Place place) {
    setState(() => _destination = place);
    _moveCamera(LatLng(place.lat, place.lng), zoom: 16);
  }

  void _clearSearch() {
    _debounceTimer?.cancel();
    _searchController.clear();
    setState(() {
      _suggestions = const [];
      _searchError = null;
      _searching = false;
    });
  }

  Future<void> _startNavigation() async {
    final destination = _destination;
    if (destination == null) return;

    final app = await showModalBottomSheet<NavigationApp>(
      context: context,
      showDragHandle: true,
      builder: (context) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Padding(
              padding: EdgeInsets.only(bottom: 8),
              child: Text('Navegar con'),
            ),
            for (final app in NavigationApp.values)
              ListTile(
                leading: Icon(
                  app == NavigationApp.googleMaps
                      ? Icons.map_outlined
                      : Icons.directions_car_outlined,
                ),
                title: Text(app.label),
                onTap: () => Navigator.of(context).pop(app),
              ),
          ],
        ),
      ),
    );
    if (app == null) return;

    final opened = await ref
        .read(navigationLauncherProvider)
        .navigateTo(lat: destination.lat, lng: destination.lng, app: app);
    if (!opened && mounted) {
      _showSnackBar('No se pudo abrir ${app.label}.');
    }
  }

  /// Mueve el mapa; antes de que el mapa esté listo se ignora (el centro
  /// inicial ya usa la posición del conductor si se conoce).
  void _moveCamera(LatLng target, {required double zoom}) {
    if (_mapReady) _mapController.move(target, zoom);
  }

  void _showSnackBar(String message) {
    showAppSnackBar(context, message, type: SnackType.error);
  }
}

class _MyLocationDot extends StatelessWidget {
  const _MyLocationDot();

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.primary,
        shape: BoxShape.circle,
        border: Border.all(color: Colors.white, width: 3),
        boxShadow: AppShadows.floating,
      ),
    );
  }
}

class _SearchBar extends StatelessWidget {
  const _SearchBar({
    required this.controller,
    required this.focusNode,
    required this.searching,
    required this.onChanged,
    required this.onClear,
  });

  final TextEditingController controller;
  final FocusNode focusNode;
  final bool searching;
  final ValueChanged<String> onChanged;
  final VoidCallback onClear;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: const BoxDecoration(
        borderRadius: AppRadius.mdAll,
        boxShadow: AppShadows.floating,
      ),
      child: TextField(
        controller: controller,
        focusNode: focusNode,
        onChanged: onChanged,
        textInputAction: TextInputAction.search,
        decoration: InputDecoration(
          hintText: '¿A dónde vas?',
          prefixIcon: const Icon(Icons.search),
          suffixIcon: searching
              ? const Padding(
                  padding: EdgeInsets.all(14),
                  child: SizedBox.square(
                    dimension: 20,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  ),
                )
              : ListenableBuilder(
                  listenable: controller,
                  builder: (context, _) => controller.text.isEmpty
                      ? const SizedBox.shrink()
                      : IconButton(
                          tooltip: 'Limpiar',
                          icon: const Icon(Icons.close),
                          onPressed: onClear,
                        ),
                ),
          contentPadding: const EdgeInsets.symmetric(vertical: 16),
        ),
      ),
    );
  }
}

class _SuggestionsList extends StatelessWidget {
  const _SuggestionsList({
    required this.suggestions,
    required this.error,
    required this.onSelected,
  });

  final List<PlaceSuggestion> suggestions;
  final String? error;
  final ValueChanged<PlaceSuggestion> onSelected;

  @override
  Widget build(BuildContext context) {
    return _Floating(
      margin: const EdgeInsets.only(top: AppSpacing.xs),
      child: Card(
        clipBehavior: Clip.antiAlias,
        child: ConstrainedBox(
          constraints: BoxConstraints(
            maxHeight: MediaQuery.sizeOf(context).height * 0.4,
          ),
          child: error != null
              ? ListTile(
                  leading: const Icon(Icons.info_outline),
                  title: Text(error!),
                )
              : ListView.separated(
                  shrinkWrap: true,
                  padding: EdgeInsets.zero,
                  itemCount: suggestions.length,
                  separatorBuilder: (_, _) => const Divider(height: 1),
                  itemBuilder: (context, index) {
                    final suggestion = suggestions[index];
                    return ListTile(
                      leading: const Icon(Icons.place_outlined),
                      title: Text(suggestion.mainText),
                      subtitle: suggestion.secondaryText.isEmpty
                          ? null
                          : Text(suggestion.secondaryText),
                      onTap: () => onSelected(suggestion),
                    );
                  },
                ),
        ),
      ),
    );
  }
}

/// Sombra suave para las cards que flotan sobre el mapa.
class _Floating extends StatelessWidget {
  const _Floating({required this.child, this.margin = EdgeInsets.zero});

  final Widget child;
  final EdgeInsetsGeometry margin;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: margin,
      child: DecoratedBox(
        decoration: const BoxDecoration(
          borderRadius: AppRadius.lgAll,
          boxShadow: AppShadows.floating,
        ),
        child: child,
      ),
    );
  }
}

class _DestinationCard extends StatelessWidget {
  const _DestinationCard({
    required this.destination,
    required this.onClose,
    required this.onNavigate,
  });

  final Place destination;
  final VoidCallback onClose;
  final VoidCallback onNavigate;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    final errorColor = Theme.of(context).colorScheme.error;

    return _Floating(
      child: Card(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.md,
            AppSpacing.xs,
            AppSpacing.xs,
            AppSpacing.md,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                children: [
                  Container(
                    width: 36,
                    height: 36,
                    decoration: BoxDecoration(
                      color: errorColor.withValues(alpha: 0.1),
                      borderRadius: AppRadius.mdAll,
                    ),
                    child: Icon(
                      Icons.location_on_rounded,
                      size: 20,
                      color: errorColor,
                    ),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          destination.name,
                          style: textTheme.titleMedium,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        Text(
                          destination.address,
                          style: textTheme.bodySmall,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    tooltip: 'Quitar destino',
                    icon: const Icon(Icons.close_rounded),
                    onPressed: onClose,
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.md),
              Padding(
                padding: const EdgeInsets.only(right: AppSpacing.xs),
                child: AppButton.primary(
                  label: 'Iniciar navegación',
                  icon: Icons.navigation_rounded,
                  onPressed: onNavigate,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _LocationBanner extends StatelessWidget {
  const _LocationBanner({required this.error, required this.onRetry});

  final Object error;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final issue = error is LocationUnavailable
        ? (error as LocationUnavailable).issue
        : null;

    final (message, action, onAction) = switch (issue) {
      LocationIssue.serviceDisabled => (
        'El GPS está desactivado.',
        'Activar',
        () => unawaited(Geolocator.openLocationSettings()),
      ),
      LocationIssue.permissionDeniedForever => (
        'Sin permiso de ubicación.',
        'Ajustes',
        () => unawaited(Geolocator.openAppSettings()),
      ),
      LocationIssue.permissionDenied => (
        'Sin permiso de ubicación.',
        'Permitir',
        onRetry,
      ),
      null => ('No se pudo obtener tu ubicación.', 'Reintentar', onRetry),
    };

    return _Floating(
      margin: const EdgeInsets.only(top: AppSpacing.xs),
      child: Card(
        child: ListTile(
          leading: Icon(
            Icons.location_off_outlined,
            color: context.palette.warning,
          ),
          title: Text(message),
          trailing: TextButton(onPressed: onAction, child: Text(action)),
        ),
      ),
    );
  }
}
