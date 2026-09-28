import 'package:url_launcher/url_launcher.dart';

/// App externa que da la navegación paso a paso con voz.
enum NavigationApp {
  googleMaps('Google Maps'),
  waze('Waze');

  const NavigationApp(this.label);

  final String label;
}

/// Abre la navegación hacia un destino en una app externa.
///
/// Usa los links universales de cada app: si está instalada se abre
/// directamente con la ruta trazada; si no, cae al navegador.
class NavigationLauncher {
  const NavigationLauncher();

  Future<bool> navigateTo({
    required double lat,
    required double lng,
    NavigationApp app = NavigationApp.googleMaps,
  }) {
    final uri = switch (app) {
      NavigationApp.googleMaps => Uri.https('www.google.com', '/maps/dir/', {
        'api': '1',
        'destination': '$lat,$lng',
        'travelmode': 'driving',
        'dir_action': 'navigate',
      }),
      NavigationApp.waze => Uri.https('waze.com', '/ul', {
        'll': '$lat,$lng',
        'navigate': 'yes',
      }),
    };
    return launchUrl(uri, mode: LaunchMode.externalApplication);
  }
}
