# Ingresos del día — lo que la app necesita del backend

La sección **Ingresos del día** de la app del conductor (spec §7.6, RF-C08) muestra el total del día y, por cada servicio, la tarifa, la comisión y lo que le queda al conductor. Las rutas actuales no alcanzan:

- `GET /conductor/resumen-hoy` da solo `{fecha, servicios, ingresos}`.
- `GET /conductor/historial` trae `pago_conductor` y `medio_pago`, pero no la tarifa (`pagos.monto_cliente`) ni la comisión (`pagos.comision_empresa`).

Se pide una **ruta nueva** (sin cambiar las existentes). Solo cubre el día de hoy: los días anteriores se ven en el Historial.

## `GET /conductor/ingresos` (implementada; la app la usa desde el 16-nov-2026)

Misma autenticación que el resto de `/conductor/...` (`Authorization: Bearer <token de Supabase>`, middleware `soloConductor`). No lleva parámetros: es **hoy en hora de Lima**.

**Qué servicios entran.** Los mismos que suma `resumenHoyDelConductor` (`src/lib/resumen.ts`), para que el Inicio y esta pantalla den el mismo total:

- los que tienen `servicios.conductor_id` = el conductor de la sesión, y
- están `finalizado` con `finalizado_en` de hoy, o `cancelado` con `cancelado_en` de hoy (estos solo suman si tienen pago, es decir, cargo por anulación).

**Respuesta `200`**

```json
{
  "fecha": "2026-10-13",
  "resumen": {
    "servicios": 4,
    "tarifa_total": 260.00,
    "comision_total": 50.00,
    "neto_total": 210.00,
    "efectivo_cobrado": 120.00
  },
  "items": [
    {
      "id": "uuid",
      "estado": "finalizado",
      "tipo_servicio": "hacia_aeropuerto",
      "terminado_en": "2026-10-13T14:32:00Z",
      "origen": { "direccion": "Av. Javier Prado Este 4600, Surco" },
      "destino": { "direccion": "Aeropuerto Jorge Chávez" },
      "medio_pago": "efectivo",
      "tarifa": 70.00,
      "comision": 14.00,
      "neto": 56.00,
      "reembolsos": 0
    }
  ]
}
```

| Campo | De dónde sale |
|---|---|
| `resumen.servicios` | Cuántos **finalizados** hay hoy (como en `resumen-hoy`; los cancelados no se cuentan, pero su cargo sí se suma en los montos). |
| `resumen.tarifa_total` | Suma de `pagos.monto_cliente` de los `items`. |
| `resumen.comision_total` | Suma de `pagos.comision_empresa`. |
| `resumen.neto_total` | Suma de `pagos.monto_conductor`. **Debe coincidir con `ingresos` de `resumen-hoy`.** |
| `resumen.efectivo_cobrado` | Suma de `pagos.monto_cliente` de los items con `medio_pago = 'efectivo'`: es el efectivo que el conductor tiene en la mano. |
| `items[].terminado_en` | `finalizado_en` o `cancelado_en`, según el estado. |
| `items[].tarifa` / `comision` / `neto` | `pagos.monto_cliente` / `comision_empresa` / `monto_conductor` del servicio; `null` si todavía no tiene pago. |
| `items[].reembolsos` | Suma de los cargos reembolsables del servicio (`cargos_servicio` con concepto `peaje` o `parqueo`), que van completos al conductor y sin comisión. `0` si no hay. |

- `items` va del más reciente al más antiguo (por `terminado_en`).
- Montos como **números** con 2 decimales (no strings).
- Sin servicios hoy: `resumen` con todo en `0` e `items: []`.

**Errores:** `{ "error": "mensaje en español" }` con `500` si falla la lectura, como el resto de rutas.

## Lo que hará la app con esto

- Arriba, el **neto del día** como cifra principal y, debajo, tarifa, comisión y servicios.
- Si hubo efectivo: **"Efectivo cobrado S/ xx"**, para que sepa cuánto tiene en la mano.
- La lista de servicios con hora, ruta corta, medio de pago, tarifa, comisión y neto. Al tocar uno se abre su detalle (`/historial/:id`, que ya existe).
