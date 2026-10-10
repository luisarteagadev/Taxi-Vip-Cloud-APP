# Product

<!-- impeccable:product-schema 1 -->

## Platform

android

## Users

Conductores autorizados de Taxi Vip Perú (Lima), registrados por la central desde el panel web; en la app solo inician sesión con las credenciales que les entregó la central.

Situación de uso principal:
- **Manejando, con el celular en un soporte**: miran la app de reojo y la tocan entre semáforos, de día y de noche.
- **Con el pasajero a bordo**: marcan llegada → inicio → fin y cobran; el pasajero puede ver la pantalla.

El trabajo que hacen con la app: saber qué servicio tienen asignado, llegar al recojo y al destino, avanzar el estado del viaje, cobrar y ver lo que ganaron.

## Product Purpose

App móvil del conductor de TaxiVip Cloud. Le permite ver los servicios que la central le asignó, ejecutarlos paso a paso (asignado → en camino → llegó → en curso → finalizado) con mapa y navegación, registrar el cobro, consultar sus ingresos del día y su historial, y (pendiente) disparar una alerta de pánico con ubicación.

Éxito: el conductor completa el servicio sin dudar qué sigue ni distraerse del manejo, y la central ve el estado y la ubicación en tiempo real.

## Positioning

Taxi Vip es un servicio **premium / ejecutivo**, no una app abierta de transporte: una central coordina y asigna cada servicio (las ofertas se aceptan por WhatsApp), con conductores seleccionados. La app no compite por viajes; es la herramienta de trabajo de un conductor de servicio VIP.

## Operating Context

- Celular Android de gama media en soporte del auto; conectividad móvil variable; uso en Lima (español de Perú, soles).
- La central opera un panel web (repo aparte) y WhatsApp; las ofertas no se muestran en la app.
- Navegación turno por turno dentro de la app (Navigation SDK de Google) hacia el recojo y el destino; la app muestra mapa con conductor, recojo, destino y la ruta.
- La ubicación del conductor se envía cada 3 min solo con la app abierta (segundo plano pendiente).

## Capabilities and Constraints

- Hecho: login, perfil (datos, turno, vehículo), servicios asignados, ventana del servicio con mapa y estimación (tiempo/km), pantalla del servicio activo con botones por estado y "Cobré" en efectivo, historial con filtros, resumen de hoy (servicios e ingresos) en Inicio, navegación dentro de la app.
- Pendiente: ingresos (módulo completo), botón de pánico, notificaciones push, ubicación en segundo plano.
- Flutter + Riverpod + go_router; lectura desde Supabase (RLS de solo lectura), escrituras por el backend del panel.
- Mapas: Google Maps + Routes API con key; respaldo OSM sin key.
- Solo español (Perú); sin tablet, sin modo offline, sin chat ni pagos in-app (fuera del MVP).
- Términos: servicio, recojo, destino, central, turno, cobro, pago al conductor.

## Brand Commitments

Solo el nombre "Taxi Vip" / "TaxiVip Driver". No existe logo, paleta ni tipografía oficiales de la marca; la identidad actual de la app (en `lib/core/theme/`) es la referencia vigente, no un mandato de la marca.

## Evidence on Hand

- `spec.md`: especificación funcional del MVP.
- No hay logo oficial, fotografía, testimonios ni datos de marca; no inventarlos.

## Product Principles

1. **Seguro al volante**: lo importante se lee de un vistazo y se toca sin precisión; una acción principal por momento del viaje.
2. **Siempre claro qué sigue**: el estado del servicio y el próximo paso dominan la pantalla.
3. **Profesional ante el pasajero**: la app es parte del servicio premium que el pasajero puede ver.
4. **Confiable con mala señal**: estados de carga, error y reintento explícitos; nunca una pantalla en blanco.

## Accessibility & Inclusion

Del spec (RNF-C08): contraste AA, áreas táctiles ≥ 44 px (en Android, 48 dp), soporte de tamaño de texto del sistema. Por el uso manejando y de noche: alto contraste y legibilidad a distancia de brazo.
