---
version: 1
slug: "ation-services-active-service-screen-dart-97b7174e"
primary_target: "lib/presentation/services/active_service_screen.dart"
related_targets: ["lib/presentation/home/home_screen.dart","lib/presentation/services/services_screen.dart","lib/presentation/auth/login_screen.dart","lib/presentation/history/history_screen.dart","lib/presentation/profile/profile_screen.dart","lib/presentation/navigation/navigation_screen.dart","lib/core/theme"]
---

# App del conductor (todas las pantallas)

Scope: toda la app (login, inicio, servicios, servicio activo, historial, perfil, navegación, menú). Mode: Operate.

Audiencia y tarea: conductor de Taxi Vip en Lima, celular en soporte, de día y de noche; mira de reojo qué sigue, avanza el estado y cobra; el pasajero puede ver la pantalla.

Restricciones: Material 3 en estructura y controles; tema oscuro por defecto (claro como opción); sin tarjetas apiladas; debe sentirse premium. Paleta anterior del panel descartada por el usuario.

## Direction contract

THESIS: Las cifras que mandan (hora, minutos al recojo, monto, placa) van como placa de rodaje: caracteres condensados en relieve sobre lámina blanca reflectiva con filo negro; todo lo demás calla sobre asfalto. Rechaza la pila de tarjetas SaaS y el mapa-con-hoja de Uber.

OWN-WORLD: Fondo asfalto grafito #15171A, un escalón #1D2024, costuras de 1 px #2E3238, texto #ECEDE8. Lámina #F2F3EE con tinta #0D0D0D y filo interior. Ámbar señal #F2B233 solo para lo pendiente (por cobrar, cambios); rojo #E5484D error; verde #4CC38A hecho. Barlow (placas y señales de California): Barlow Condensed para cifras de placa, Semi Condensed en versales para etiquetas, Barlow para texto. Esquinas de 4–6 px. Secciones con filetes, nunca cajas con borde; sin íconos de color por dato.

STORY: De un vistazo el conductor sabe qué hacer ahora, dónde y a qué hora; toca una lámina grande; ve su paso marcado con la hora. El pasajero ve una herramienta sobria y profesional.

FIRST VIEWPORT: Servicio activo: barra de asfalto con título; arriba la placa con la cifra del momento (“RECOJO 14:30” / “S/ 45.00”) y a su lado la acción en versales; debajo la dirección a tamaño de titular; mapa oscuro con la ruta en ámbar; los pasos como lista cronometrada con horas alineadas a la derecha; la acción principal como lámina blanca de 56 dp fija abajo.

FORM: Placa y asfalto, candidata 3 de mi lista de la segunda tirada; seed key 9529be35 (reroll 1). Raises: el próximo servicio se levanta y el resto se atenúa (muro de streaming); cada paso con su hora pegada al margen derecho (carátula de casete); los cambios de estado son un corte seco, sin fundidos (manual de acetato). Movimiento firmado: la placa cambia de cifra con un corte seco al avanzar el paso.

FINISH: unreviewed and undocumented is unfinished; this build ends with the finish review, the verdict, DESIGN.md, and every shipping raster carrying its provenance
