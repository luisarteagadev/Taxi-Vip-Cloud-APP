# Botón de pánico — lo que la app necesita del backend

La app del conductor ya tiene el botón (SOS en la barra superior de Inicio, Servicios, Historial, Perfil, del servicio en curso y de la navegación). Al tocarlo hay una cuenta regresiva de 3 s con opción de cancelar; si no se cancela, la app llama a la ruta de abajo.

## `POST /conductor/panico` (pendiente)

Misma autenticación que el resto de `/conductor/...` (`Authorization: Bearer <token de Supabase>`, middleware `soloConductor`).

**Body**

```json
{ "lat": -12.0921, "lng": -77.0215, "servicio_id": "uuid-opcional" }
```

- `lat`, `lng`: números (posición del GPS; si tarda, la última conocida).
- `servicio_id`: opcional. Es el servicio que el conductor está viendo o, si no, su viaje en marcha (`en_camino`, `llego` o `en_curso`).

**Qué se espera que haga**

1. Insertar en `alertas_panico`: `conductor_id` (el de la sesión), `servicio_id`, `ubicacion_lat`, `ubicacion_lng` (`estado` queda en `activa` por defecto).
2. Avisar a la central. El medio lo decide el backend: por ejemplo, un WhatsApp con el nombre del conductor, la placa, el servicio y un link de Google Maps.

**Respuestas**

- `200`/`201`: cualquier JSON (la app solo mira el código), p. ej. `{ "id": "...", "creado_en": "..." }`.
- `400`: `{ "error": "mensaje en español" }`. La app muestra el mensaje y no reintenta.
- `5xx` o sin conexión: la app reintenta 3 veces (cada 2 s) y luego ofrece "Reintentar" y "Llamar al 105".

## Opcional, para después: `GET /conductor/panico/activa`

Hoy la app muestra "ALERTA ACTIVA" hasta que el conductor toca "Ya estoy bien" (eso solo oculta el aviso en la app). Si esta ruta existe, la app puede mostrar cuándo la central la atendió:

```json
{ "id": "...", "estado": "activa | atendida | cerrada", "creado_en": "...", "atendido_por": "Operador", "atendido_en": "..." }
```

o `null` si el conductor no tiene ninguna alerta abierta.
