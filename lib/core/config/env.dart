/// Variables de entorno pobladas en tiempo de compilación vía
/// `--dart-define-from-file=env/<flavor>.json`. Ver `.env.example`.
class Env {
  const Env._();

  static const String supabaseUrl = String.fromEnvironment('SUPABASE_URL');

  static const String supabaseAnonKey = String.fromEnvironment(
    'SUPABASE_ANON_KEY',
  );

  /// Key de Google Maps Platform. La usan el SDK nativo del mapa (Android lo
  /// lee en Gradle, iOS en `AppDelegate`) y las llamadas a Routes API.
  static const String googleMapsApiKey = String.fromEnvironment(
    'GOOGLE_MAPS_API_KEY',
  );

  /// Backend del panel (rutas `/conductor/...`, ver API_CONDUCTOR.md).
  /// En dev apunta al backend local vía `adb reverse tcp:3000 tcp:3000`.
  static const String backendUrl = String.fromEnvironment('BACKEND_URL');

  /// Firebase (notificaciones push de ofertas, ver services/push_service.dart).
  /// Se copian de la consola de Firebase: Configuración del proyecto → Tus
  /// apps. Si faltan, la app funciona igual pero sin notificaciones: las
  /// ofertas se ven solo con la app abierta.
  static const String firebaseApiKey = String.fromEnvironment(
    'FIREBASE_API_KEY',
  );

  static const String firebaseProjectId = String.fromEnvironment(
    'FIREBASE_PROJECT_ID',
  );

  static const String firebaseMessagingSenderId = String.fromEnvironment(
    'FIREBASE_MESSAGING_SENDER_ID',
  );

  static const String firebaseAndroidAppId = String.fromEnvironment(
    'FIREBASE_ANDROID_APP_ID',
  );

  static const String firebaseIosAppId = String.fromEnvironment(
    'FIREBASE_IOS_APP_ID',
  );

  static const String appEnv = String.fromEnvironment(
    'APP_ENV',
    defaultValue: 'dev',
  );
}
