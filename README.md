# TaxiVip Driver

App móvil del conductor de Taxi Vip Perú (Flutter + Supabase). Ver `spec.md` para la especificación completa.

## Requisitos

- Flutter 3.35+ / Dart 3.9+
- Android Studio / Xcode para compilar cada plataforma

## Configuración de entorno

La app lee `SUPABASE_URL`, `SUPABASE_ANON_KEY`, `GOOGLE_MAPS_API_KEY` y `APP_ENV` en tiempo de compilación vía `--dart-define-from-file`. Hay un archivo por flavor en `env/`:

- `env/dev.json`
- `env/staging.json`
- `env/prod.json`

Estos tres archivos están en `.gitignore` (contienen credenciales). Al clonar el repo, cópialos desde sus plantillas y completa tus credenciales reales de Supabase (Project Settings > API):

```
cp env/dev.example.json env/dev.json
cp env/staging.example.json env/staging.json
cp env/prod.example.json env/prod.json
```

### Mapas

La pantalla **Navegación** (mapa + buscador de direcciones) funciona **sin API key**:

- Mapa: OpenStreetMap vía `flutter_map`.
- Búsqueda de direcciones: [Photon](https://photon.komoot.io) (datos OSM).
- "Iniciar navegación" abre Google Maps o Waze con la ruta (sin costo).

Los servidores públicos de OSM y Photon son de uso justo: sirven para desarrollo y pruebas, no para producción con toda la flota.

#### Google Maps (opcional)

Si `GOOGLE_MAPS_API_KEY` tiene valor, la búsqueda usa Google Places automáticamente. El mapa sigue siendo OSM hasta cambiar el widget en `lib/presentation/navigation/navigation_screen.dart` por `GoogleMap` (el SDK nativo ya está configurado). En Google Cloud Console, en el proyecto de la key:

1. Habilita **Maps SDK for Android**, **Maps SDK for iOS** y **Places API (New)**.
2. Crea una API key y ponla en `GOOGLE_MAPS_API_KEY` de cada `env/<flavor>.json`.
3. Restringe la key a esas tres APIs.

La misma key la usan el SDK nativo (Android la inyecta en el manifest desde `android/app/build.gradle.kts`; iOS la lee en `AppDelegate.swift`) y las llamadas HTTP a Places.

### Notificaciones push (ofertas)

Las ofertas, cancelaciones y reasignaciones de la central llegan como
notificación push (Firebase Cloud Messaging); el conductor acepta o rechaza en
la app (Inicio o Servicios). Sin Firebase la app funciona igual, pero las
ofertas solo se ven con la app abierta (se revisan cada 15 s).

1. En la consola de Firebase, crea un proyecto y agrega una app **Android** con
   el paquete de cada flavor (`applicationId` en `android/app/build.gradle.kts`).
   Para iOS, agrega la app iOS y sube la llave APNs en *Cloud Messaging*.
2. De *Configuración del proyecto → Tus apps*, copia en cada
   `env/<flavor>.json`: `FIREBASE_API_KEY`, `FIREBASE_PROJECT_ID`,
   `FIREBASE_MESSAGING_SENDER_ID`, `FIREBASE_ANDROID_APP_ID` y
   `FIREBASE_IOS_APP_ID`.
3. En el backend del panel, configura `FIREBASE_SERVICE_ACCOUNT` (ver el README
   del panel).

## Flavors

El proyecto tiene 3 flavors: `dev`, `staging`, `prod` (Android e iOS).

Correr en modo desarrollo:

```
flutter run --flavor dev -t lib/main.dart --dart-define-from-file=env/dev.json
```

Compilar un APK de staging:

```
flutter build apk --flavor staging -t lib/main.dart --dart-define-from-file=env/staging.json
```

Sustituye `dev` por `staging` o `prod` según corresponda.

## Estado del proyecto

Fase 0 (setup) completada: dependencias base, lint (`very_good_analysis`), tema provisional, flavors, config de entorno, y esqueleto de navegación (Splash → Login/Home, ambos placeholder). La lógica real de negocio se implementa fase por fase según `spec.md`.
