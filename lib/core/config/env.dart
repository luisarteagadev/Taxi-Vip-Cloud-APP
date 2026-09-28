/// Variables de entorno pobladas en tiempo de compilación vía
/// `--dart-define-from-file=env/<flavor>.json`. Ver `.env.example`.
class Env {
  const Env._();

  static const String supabaseUrl = String.fromEnvironment('SUPABASE_URL');

  static const String supabaseAnonKey = String.fromEnvironment(
    'SUPABASE_ANON_KEY',
  );

  /// Key de Google Maps Platform. La usan el SDK nativo del mapa (Android lo
  /// lee en Gradle, iOS en `AppDelegate`) y las llamadas a Places API.
  static const String googleMapsApiKey = String.fromEnvironment(
    'GOOGLE_MAPS_API_KEY',
  );

  /// Backend del panel (rutas `/conductor/...`, ver API_CONDUCTOR.md).
  /// En dev apunta al backend local vía `adb reverse tcp:3000 tcp:3000`.
  static const String backendUrl = String.fromEnvironment('BACKEND_URL');

  static const String appEnv = String.fromEnvironment(
    'APP_ENV',
    defaultValue: 'dev',
  );
}
