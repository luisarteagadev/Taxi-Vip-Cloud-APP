# TaxiVip Cloud — App del Conductor (Flutter + Supabase)

> **Para Claude Code:** este documento describe **solo la app móvil del conductor**. El panel web administrativo y el bot de WhatsApp del pasajero son piezas separadas y **no** entran aquí. Antes de codificar, lee el archivo completo, propón un plan por fases (empieza por la Fase 0) y consulta al usuario sobre los puntos marcados como **[POR DECIDIR]** al final.

---

## 1. Resumen ejecutivo

**Nombre:** TaxiVip Driver (app del conductor)
**Plataforma:** App móvil nativa multiplataforma con **Flutter** (Android + iOS).
**Backend:** **Supabase** (Postgres + Auth + Realtime + Storage + RLS + Edge Functions).
**Rol del usuario final:** conductor de Taxi Vip Perú.

**Qué hace la app en una frase:**
Permite que un conductor inicie turno, reciba en tiempo real los servicios que la central le asigna, los ejecute paso a paso (llegada → inicio → fin) con navegación integrada, consulte sus ingresos del día, dispare un botón de pánico con ubicación, y revise su historial — todo sincronizado con Supabase.

---

## 2. Objetivo del MVP

App Flutter funcional en Android (y opcionalmente iOS) que cubra:

1. Login del conductor (Supabase Auth).
2. Control de turno (toggle disponible / no disponible) + envío periódico de ubicación.
3. Recepción en tiempo real (Supabase Realtime + push) de servicios asignados.
4. Pantalla de servicio entrante con **aceptar / rechazar** y temporizador.
5. Servicio activo con navegación al origen y luego al destino (deep-link a Google Maps o vista embebida).
6. Marcas cronológicas **llegada → inicio → fin** con timestamp y validación de secuencia.
7. Consulta de ingresos del día (total y detalle por servicio).
8. **Botón de pánico** con envío inmediato de ubicación al panel de la central.
9. Historial de servicios ejecutados con filtros básicos.

---

## 3. Alcance

### 3.1 Dentro del alcance
- App Flutter para **Android** (mínimo API 24) y **iOS 13+** — ambas plataformas dentro del MVP.
- Login, cierre de sesión y recuperación de contraseña vía Supabase Auth.
- Ubicación GPS del conductor en background (respetando políticas de Play/App Store).
- Push notifications para servicios entrantes.
- Comunicación con Supabase (Postgres + Realtime + Storage).
- Modo online estricto para operar (offline queda fuera del MVP).
- Idioma español (Perú).

### 3.2 Fuera del alcance del MVP
- Chat con el pasajero dentro de la app.
- Pagos in-app.
- Modo offline con sincronización posterior.
- Watch app o widgets.
- Tablet layout.
- Multi-idioma.
- Onboarding con verificación de documentos del conductor (se asume que el registro lo hace el administrador desde el panel web).

---

## 4. Actor único

| Actor | Descripción |
|---|---|
| **Conductor** | Chofer autorizado de Taxi Vip Perú, previamente registrado en Supabase por el administrador desde el panel web. |

**Precondición del sistema:** el registro del conductor (datos personales, vehículo asignado, licencia, contrato) se hace **fuera** de esta app. Al abrir la app por primera vez, el conductor solo hace login con las credenciales que le entregó la central.

---

## 5. Arquitectura

```
┌───────────────────────────────────────────┐
│         App Flutter (Conductor)           │
│                                           │
│  ┌─────────────┐    ┌──────────────────┐  │
│  │  UI Layer   │    │ State Management │  │
│  │ (screens/   │◀──▶│    (Riverpod)    │  │
│  │  widgets)   │    └────────┬─────────┘  │
│  └─────────────┘             │            │
│                              ▼            │
│  ┌────────────────────────────────────┐   │
│  │  Data Layer (repositories)         │   │
│  │  - AuthRepo   - ServiceRepo        │   │
│  │  - LocationRepo  - EarningsRepo    │   │
│  │  - PanicRepo  - HistoryRepo        │   │
│  └────────┬──────────────────┬────────┘   │
│           │                  │            │
│           ▼                  ▼            │
│  ┌────────────────┐  ┌────────────────┐   │
│  │ Supabase SDK   │  │ Native services│   │
│  │ (supabase_     │  │ - geolocator   │   │
│  │  flutter)      │  │ - firebase_msg │   │
│  │                │  │ - url_launcher │   │
│  └───────┬────────┘  └────────────────┘   │
└──────────┼────────────────────────────────┘
           │  HTTPS / WSS
           ▼
┌───────────────────────────────────────────┐
│              Supabase Cloud               │
│                                           │
│  Auth │ Postgres │ Realtime │ Storage │   │
│  Edge Functions │ RLS Policies           │
└───────────────────────────────────────────┘
                    │
                    ▼
        ┌───────────────────────┐
        │  Firebase Cloud       │
        │  Messaging (FCM)      │  ← push nativo
        └───────────────────────┘
```

**Notas de arquitectura:**
- **Supabase Realtime** es el canal principal para asignaciones y cambios de estado del servicio (suscripción a filas del conductor).
- **FCM** es el canal secundario (wake-up push) para llegar al conductor con la app en background o cerrada. La suscripción en Realtime cubre la app en primer plano.
- **Edge Functions** para operaciones que no deben ejecutarse desde el cliente: liquidación (comisión 80/20), sellado de timestamps confiables, disparo del pánico con notificación al panel.

---

## 6. Stack técnico

| Capa | Elección |
|---|---|
| Framework | **Flutter 3.x** (Dart 3.x) |
| Estado | **Riverpod 2** (default; alternativas: Bloc / Provider) |
| Navegación | **go_router** |
| Cliente Supabase | **supabase_flutter** |
| Ubicación | **geolocator** + **flutter_background_geolocation** (o `flutter_background_service` si se prefiere open source puro) |
| Mapa (opcional in-app) | **google_maps_flutter** |
| Navegación externa | **url_launcher** (deep-link a Google Maps / Waze) |
| Push | **firebase_messaging** (FCM) + **flutter_local_notifications** |
| Formularios / validación | **flutter_hooks** + **reactive_forms** o Riverpod nativo |
| HTTP auxiliar | **dio** (para llamadas a Edge Functions) |
| Persistencia local | **shared_preferences** (settings) y **hive** (cache liviano) |
| Manejo de fecha/hora | **timezone** + **intl** (todo en America/Lima) |
| Testing | **flutter_test** + **mocktail** + **integration_test** |
| Formato / lint | **very_good_analysis** o **flutter_lints** |
| CI/CD | **GitHub Actions** + **Fastlane** (build y firmado) |
| Observabilidad | **Sentry** (`sentry_flutter`) + logs |

**Requisitos mínimos:**
- Android: `minSdkVersion 24`, `targetSdkVersion` más reciente estable.
- iOS: 13.0+.
- Permisos: ubicación (foreground + background), notificaciones, red.

---

## 7. Pantallas de la app

### 7.1 Splash / Bootstrap
- Verifica sesión en Supabase.
- Si hay sesión válida → Home.
- Si no → Login.

### 7.2 Login
- Email + contraseña (Supabase Auth).
- Recuperación de contraseña por email (magic link o reset link de Supabase).
- Mensajes de error claros (usuario deshabilitado, credenciales incorrectas, sin conexión).

### 7.3 Home (turno)
- **Toggle grande: Disponible / No disponible** (RF-11 control de turno).
- Estado del conductor con color e ícono claros.
- Última ubicación reportada.
- Contador rápido: servicios de hoy, ingresos de hoy.
- Accesos: Ingresos del día, Historial, Perfil.
- **Botón de pánico** siempre visible (esquina inferior, color de emergencia).

### 7.4 Servicio entrante (modal / pantalla completa)
- Se dispara por push o por Realtime cuando la central le asigna un servicio.
- Muestra: origen, destino, tipo de servicio, tarifa estimada, distancia estimada, nombre del cliente (según política de privacidad).
- Botones **Aceptar** / **Rechazar** con temporizador (default 30 s) — si expira, se marca como no aceptado y se libera para reasignación.
- Sonido/vibración diferenciados.

### 7.5 Servicio activo
- Bloqueo de retroceso mientras el servicio esté activo (para no perderlo por error).
- Barra de estado con las tres marcas secuenciales:
  1. **Voy en camino** (default al aceptar).
  2. **Llegué al punto de recojo** (marca `llegada`).
  3. **Iniciar servicio** (marca `inicio`, solo habilitado tras llegada).
  4. **Finalizar servicio** (marca `fin`, solo habilitado tras inicio).
- Botón **Navegar** que abre Google Maps con la ruta al origen (antes de inicio) o al destino (después de inicio).
- Datos del pasajero permitidos (nombre y referencia; **nunca** teléfono directo).
- Botón de pánico visible.

### 7.6 Ingresos del día (CU-12, RF-15)
- Total acumulado del día.
- Lista de servicios finalizados con hora, tarifa, comisión y monto neto.
- Filtro por rango de fecha (últimos 7/15/30 días).

### 7.7 Historial de servicios
- Lista paginada de servicios pasados.
- Filtro por estado (finalizado, cancelado) y por fecha.
- Detalle de cada servicio (mismo layout que Servicio activo pero de solo lectura).

### 7.8 Alerta de pánico (CU-13, RF-16)
- Botón grande accesible desde Home y Servicio activo.
- Confirmación mínima (1 tap adicional para evitar disparos accidentales, con countdown de 3 s para cancelar).
- Al disparar: envía a Supabase la alerta con `conductor_id`, `servicio_id` (si hay), lat/lng, timestamp.
- Feedback visual/sonoro de que la alerta salió.
- Estado "Alerta activa" hasta que la central la marque como atendida.

### 7.9 Perfil
- Datos del conductor y del vehículo asignado (solo lectura).
- Cambiar contraseña.
- Cerrar sesión.
- Versión de la app.

---

## 8. Requerimientos funcionales (subset del conductor)

| ID | Requerimiento | Prioridad |
|---|---|---|
| RF-C01 | Login y logout con Supabase Auth. | Alta |
| RF-C02 | Control de turno: disponible / no disponible. | Alta |
| RF-C03 | Envío periódico de ubicación mientras está disponible. | Alta |
| RF-C04 | Recepción de asignación de servicio en tiempo real. | Alta |
| RF-C05 | Aceptar o rechazar un servicio dentro de un timeout configurable. | Alta |
| RF-C06 | Registrar `llegada`, `inicio`, `fin` en orden secuencial estricto con timestamp. | Alta |
| RF-C07 | Abrir navegación externa (Google Maps) hacia origen y luego destino. | Media |
| RF-C08 | Consultar ingresos del día (total y detalle). | Alta |
| RF-C09 | Consultar historial de servicios propios con filtros. | Media |
| RF-C10 | Botón de pánico con envío de ubicación en un solo flujo. | Alta |
| RF-C11 | Recibir push notifications aun con la app cerrada / en background. | Alta |
| RF-C12 | Cambiar contraseña desde el perfil. | Media |
| RF-C13 | Cierre de sesión seguro (limpia tokens locales). | Alta |
| RF-C14 | Nunca mostrar el teléfono del pasajero (solo datos autorizados). | Alta |
| RF-C15 | Manejo de errores de red con reintentos y mensajes claros. | Alta |

---

## 9. Requerimientos no funcionales

| ID | Requerimiento | Umbral |
|---|---|---|
| RNF-C01 | Tiempo de arranque de la app. | ≤ 3 s en dispositivo gama media |
| RNF-C02 | Latencia de recepción de asignación (Realtime). | ≤ 5 s p95 desde que la central asigna |
| RNF-C03 | Consumo de batería con turno activo. | Comparable a apps tipo Uber/Cabify; usar location updates con intervalos adaptativos |
| RNF-C04 | Cifrado en tránsito. | TLS 1.2+ (Supabase por default) |
| RNF-C05 | Cifrado en reposo. | Reposo cifrado en Supabase; nada sensible en `shared_preferences` sin cifrar |
| RNF-C06 | Seguridad de datos. | Row Level Security activo en todas las tablas |
| RNF-C07 | Compatibilidad. | Android 7.0+ (API 24) y iOS 13+ |
| RNF-C08 | Accesibilidad básica. | Contraste AA, tap targets ≥ 44 px, soporte de dynamic type |

---

## 10. Modelo de datos en Supabase (tablas relevantes para el conductor)

> El esquema completo del sistema se maneja fuera de esta app; aquí se listan solo las tablas y campos que la app del conductor lee/escribe.

- **`conductores`** — datos del conductor (`id`, `user_id`, `nombres`, `dni`, `telefono`, `licencia`, `foto_url`, `calificacion_promedio`, `activo`, `disponible`, `ultima_lat`, `ultima_lng`, `ultima_ubicacion_at`).
- **`vehiculos`** — vehículo asignado (`id`, `placa`, `marca`, `modelo`, `tipo`, `conductor_asignado_id`).
- **`servicios`** — servicios del sistema (`id`, `id_publico`, `origen_lat`, `origen_lng`, `origen_texto`, `destino_lat`, `destino_lng`, `destino_texto`, `tipo_servicio`, `fecha_hora_solicitada`, `tarifa_calculada`, `estado`, `empresa_cliente_id`, `persona_autorizada_id`).
- **`asignaciones`** — asignación de un servicio a un conductor (`id`, `servicio_id`, `conductor_id`, `vehiculo_id`, `tipo_asignacion`, `estado` [`pendiente_aceptacion` | `aceptada` | `rechazada` | `expirada`], `expira_at`, `created_at`).
- **`eventos_servicio`** — bitácora del ciclo del servicio (`id`, `servicio_id`, `tipo` [`asignado` | `aceptado` | `llegada` | `inicio` | `fin` | `cancelado`], `timestamp`, `actor`, `meta_json`).
- **`ingresos_conductor_v`** — **vista** que calcula ingresos por conductor y fecha (o consulta SQL directa; la app lee).
- **`alertas_panico`** — (`id`, `conductor_id`, `servicio_id`, `lat`, `lng`, `timestamp`, `atendida`, `atendida_por`, `fecha_atencion`).
- **`personas_autorizadas`** — solo lectura para nombre y referencia del pasajero (nunca teléfono).

### Row Level Security (RLS) — reglas mínimas

- El conductor **solo lee/escribe** sus propias filas en `conductores`, `asignaciones`, `eventos_servicio`, `alertas_panico`.
- El conductor **lee** el servicio (`servicios`) asociado a una asignación activa suya.
- El conductor **lee** el vehículo (`vehiculos`) donde `conductor_asignado_id = self.id`.
- El conductor **lee** los datos autorizados de `personas_autorizadas` solo en el contexto de un servicio activo suyo (a través de una vista o una `SECURITY DEFINER function`).
- El conductor **nunca** puede leer teléfonos de pasajeros ni datos de otros conductores.

Ejemplo (Postgres) — política sobre `asignaciones`:

```sql
create policy "conductor_lee_sus_asignaciones"
on public.asignaciones for select
using (
  conductor_id = (
    select id from public.conductores where user_id = auth.uid()
  )
);
```

---

## 11. Realtime: qué se suscribe la app

Al abrir la app y con sesión válida, la app se suscribe a:

- **Cambios en `asignaciones`** donde `conductor_id = self.id` y `estado = 'pendiente_aceptacion'` → dispara pantalla de Servicio entrante.
- **Cambios en `servicios`** donde el servicio pertenece a una asignación activa suya → refresca estado (por si la central cancela).
- **Cambios en `alertas_panico`** donde `conductor_id = self.id` → refleja `atendida`.

Complemento con **FCM push** para asegurar entrega cuando la app está cerrada.

---

## 12. Edge Functions (Supabase) usadas por la app

- **`accept_assignment(assignment_id)`** — el conductor acepta; la función valida timeout y actualiza estado atómicamente.
- **`reject_assignment(assignment_id, motivo?)`** — el conductor rechaza; la función libera el servicio para reasignación.
- **`mark_service_event(service_id, tipo)`** — marca `llegada` / `inicio` / `fin` validando la secuencia; devuelve error si el orden es inválido.
- **`fire_panic(service_id?, lat, lng)`** — crea la alerta y notifica al panel (por Realtime al canal `alertas` y opcionalmente por push a los operadores).
- **`get_daily_earnings(fecha)`** — devuelve total del día y detalle por servicio (aplica comisión 80/20).

Estas funciones existen para blindar reglas de negocio críticas contra clientes maliciosos y para poder auditar centralizadamente.

---

## 13. Notificaciones push

- Al login, la app registra su **token FCM** contra `conductores.fcm_token`.
- Al logout, borra el token.
- Payload típico de asignación entrante:

  ```json
  {
    "type": "assignment_new",
    "assignment_id": "…",
    "service_id": "…",
    "expira_at": "…"
  }
  ```

- Al recibir el push, la app abre directamente la pantalla de Servicio entrante (deep link interno).
- `firebase_messaging` + `flutter_local_notifications` para mostrar la notificación en primer plano.

---

## 14. Ubicación en background

- Con turno **disponible**, la app envía ubicación cada N segundos (default 15 s) o cuando el conductor se mueve más de M metros (default 50 m).
- Con turno **no disponible** o sesión cerrada, se detiene el envío.
- Se actualiza `conductores.ultima_lat`, `ultima_lng`, `ultima_ubicacion_at`.
- Manejo cuidadoso de permisos:
  - Android 10+: solicitar `ACCESS_BACKGROUND_LOCATION` con la justificación adecuada.
  - iOS: `NSLocationAlwaysAndWhenInUseUsageDescription` + `UIBackgroundModes: location`.
- Cumplir con las políticas de Play Store y App Store sobre uso de ubicación en background.

---

## 15. Estructura sugerida del proyecto Flutter

```
taxivip_driver/
├── android/
├── ios/
├── lib/
│   ├── main.dart
│   ├── app.dart
│   ├── router.dart
│   ├── core/
│   │   ├── config/        # env, constants
│   │   ├── theme/         # colores, tipografías, spacing
│   │   ├── errors/
│   │   └── utils/
│   ├── data/
│   │   ├── models/        # DTOs / freezed classes
│   │   ├── repositories/  # impl
│   │   └── sources/
│   │       ├── supabase/  # queries y RPCs
│   │       └── local/     # hive, shared_preferences
│   ├── domain/
│   │   ├── entities/
│   │   ├── repositories/  # interfaces
│   │   └── usecases/
│   ├── presentation/
│   │   ├── auth/
│   │   ├── home/
│   │   ├── incoming/
│   │   ├── active_service/
│   │   ├── earnings/
│   │   ├── history/
│   │   ├── panic/
│   │   ├── profile/
│   │   └── widgets/
│   ├── providers/         # Riverpod providers
│   └── services/
│       ├── auth_service.dart
│       ├── location_service.dart
│       ├── notifications_service.dart
│       ├── realtime_service.dart
│       └── supabase_client.dart
├── test/
├── integration_test/
├── assets/
│   ├── icons/
│   ├── images/
│   └── sounds/
├── .env.example
├── pubspec.yaml
├── analysis_options.yaml
├── README.md
└── spec.md                # este archivo
```

---

## 16. Fases de implementación

> **Instrucción para Claude Code:** implementa fase por fase. Antes de la Fase 0, propón el plan y espera confirmación. Antes de cada fase, muestra un mini plan (archivos que crearás y test que correrás).

### Fase 0 — Setup del proyecto
- [ ] Crear proyecto Flutter (`flutter create`) con nombre `taxivip_driver` y organización.
- [ ] Configurar `analysis_options.yaml` con `very_good_analysis`.
- [ ] Configurar `flavors` (dev / staging / prod) y `--dart-define` para variables sensibles.
- [ ] Añadir dependencias base (`supabase_flutter`, `riverpod`, `go_router`, `geolocator`, `firebase_messaging`, `sentry_flutter`, `intl`, `dio`, `url_launcher`).
- [ ] Configurar tema (light + dark), colores y tipografía provisionales.
- [ ] Configurar `.env.example` y `lib/core/config/env.dart`.
- [ ] Bootstrap: pantalla Splash → decide Auth vs Home.

### Fase 1 — Auth y esqueleto de navegación
- [ ] Login con Supabase Auth (email + password).
- [ ] Recuperación de contraseña (magic link).
- [ ] Guardar sesión y auto-login.
- [ ] Home mínimo (con el toggle en falso y datos mockeados).
- [ ] Perfil mínimo (leer `conductores` propio, botón logout).
- [ ] Rutas protegidas con `go_router` + guardas por sesión.

### Fase 2 — Turno y ubicación
- [ ] Toggle disponible / no disponible → actualiza `conductores.disponible`.
- [ ] Servicio de ubicación en foreground.
- [ ] Ubicación en background respetando permisos y políticas de tienda.
- [ ] Guardado de `ultima_lat`, `ultima_lng`, `ultima_ubicacion_at` a intervalos adaptativos.
- [ ] Indicador visual del estado y última ubicación reportada.

### Fase 3 — Recepción y aceptación de servicio
- [ ] Suscripción Realtime a `asignaciones` del conductor.
- [ ] Pantalla de Servicio entrante con temporizador y sonido/vibración.
- [ ] Llamada a Edge Function `accept_assignment` / `reject_assignment`.
- [ ] Deep link desde push FCM a la pantalla de Servicio entrante.
- [ ] Manejo de expiración por timeout.

### Fase 4 — Servicio activo
- [ ] Pantalla de Servicio activo con estados secuenciales.
- [ ] Botones `Llegué`, `Iniciar`, `Finalizar` con validación de secuencia.
- [ ] Llamada a Edge Function `mark_service_event`.
- [ ] Botón `Navegar` con deep link a Google Maps.
- [ ] Bloqueo de retroceso mientras el servicio está activo.
- [ ] Actualización en Realtime si la central cancela.

### Fase 5 — Ingresos e historial
- [ ] Vista Ingresos del día (lee de `ingresos_conductor_v` o RPC `get_daily_earnings`).
- [ ] Filtros por rango de fecha.
- [ ] Historial paginado con filtros por estado y fecha.
- [ ] Detalle de servicio pasado (solo lectura).

### Fase 6 — Alerta de pánico
- [ ] Botón visible en Home y Servicio activo.
- [ ] Confirmación con countdown de 3 s.
- [ ] Llamada a Edge Function `fire_panic` con ubicación.
- [ ] Estado "alerta activa" y desactivación cuando la central la marca como atendida (por Realtime).

### Fase 7 — Notificaciones push
- [ ] Integración FCM (Android + iOS).
- [ ] Registro de token en `conductores.fcm_token`.
- [ ] Manejo de mensajes en foreground, background y app terminada.
- [ ] Deep-linking a la pantalla correspondiente.

### Fase 8 — Endurecimiento
- [ ] Pruebas unitarias (repos, use cases, formateo de ingresos).
- [ ] Pruebas de widget clave (Login, Home, Servicio entrante, Servicio activo).
- [ ] Pruebas de integración de un flujo end-to-end (login → aceptar → llegada → inicio → fin).
- [ ] Manejo consistente de errores de red y de Supabase.
- [ ] Sentry integrado y probado.
- [ ] Auditar consumo de batería en escenario real.

### Fase 9 — Release
- [ ] Configurar íconos, splash y permisos por plataforma.
- [ ] Firmar builds (Android release + iOS si aplica).
- [ ] GitHub Actions para build automatizado (`flutter build apk --split-per-abi`).
- [ ] Publicación en Play Store interno / Firebase App Distribution.
- [ ] Documentación en `README.md` + `docs/manual-conductor.md`.

---

## 17. Criterios de aceptación

- Un conductor puede loguearse, marcar turno, recibir un servicio en menos de 5 s desde que la central asigna, aceptarlo, ejecutarlo con las tres marcas y verlo reflejado en sus ingresos, todo desde el dispositivo.
- El botón de pánico llega a la central en menos de 3 s con la ubicación correcta.
- El teléfono del pasajero **nunca** aparece en ninguna pantalla ni en ningún payload que llegue al conductor.
- Las políticas RLS impiden que un conductor lea datos de otro conductor o de servicios que no le pertenezcan (probado con un usuario de test).
- La app compila y corre en Android 7.0+ y iOS 13+ sin warnings críticos.

---

## 18. [POR DECIDIR] — Preguntas para el usuario

Antes de comenzar la Fase 0, Claude Code confirma con el usuario:

1. **Plataformas objetivo del MVP:** Android + iOS (decidido).
2. **State management:** ¿Riverpod (default) o Bloc o Provider?
3. **Mapa in-app:** ¿usamos `google_maps_flutter` (requiere API key con costos) o basta con deep-link a Google Maps por `url_launcher` para el MVP?
4. **Push:** ¿FCM (default, gratis y estándar) o OneSignal / Supabase con webhooks?
5. **Ubicación en background:** ¿`flutter_background_geolocation` (paga a partir de cierto uso comercial pero más robusto) o `flutter_background_service` + `geolocator` (open source puro)?
6. **Timeout de aceptación** de un servicio entrante: default 30 s, ¿confirmas o cambias?
7. **Frecuencia de envío de ubicación con turno activo:** default cada 15 s o cada 50 m de desplazamiento; ¿ajustar?
8. **Comisión 80/20:** ¿se calcula en Edge Function al finalizar el servicio (default) o hay excepciones por tipo de servicio?
9. **Marca visual del conductor:** ¿hay logo, paleta y tipografía definidos por Taxi Vip Perú, o se usan defaults?
10. **Registro del conductor:** confirmar que **siempre** lo hace el administrador desde el panel web y la app solo permite login (asumido en este spec).
11. **Idioma:** español Perú, sin multi-idioma en el MVP (asumido).
12. **Sentry:** ¿ya hay proyecto Sentry o hay que crearlo desde cero?
13. **Distribución para pruebas:** ¿Firebase App Distribution, Play Store Internal Testing, o APK compartido directamente?

---

**Fin del documento.**
