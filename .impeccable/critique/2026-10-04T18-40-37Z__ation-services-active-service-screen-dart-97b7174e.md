---
target: pantalla del servicio activo
total_score: 21
max_score: 40
na_heuristics: 
p0_count: 0
p1_count: 4
target_identity: "file:D:\\Proyectos\\taxivip_driver\\lib\\presentation\\services\\active_service_screen.dart"
target_fingerprint: "sha256:1f7441e96bae5badedc992d03ff8620e5a7ef546cb4ea7e6576a94a1d7af94e0"
target_path: "D:\\Proyectos\\taxivip_driver\\lib\\presentation\\services\\active_service_screen.dart"
timestamp: 2026-10-04T18-40-37Z
slug: ation-services-active-service-screen-dart-97b7174e
---
Method: dual-agent (A: design review · B: detector + static scan). Native Flutter: no browser overlay; detector does not parse Dart; no device screenshots (app was not open).

## Design Health Score
| # | Heuristic | Score | Key Issue |
|---|---|---|---|
| 1 | Visibility of System Status | 2 | No live update (central cancel unseen until pull-to-refresh); advancing state gives no confirmation; GPS read once |
| 2 | Match System / Real World | 3 | Good vocabulary; title "Servicio en curso" even in asignado / loading from historial |
| 3 | User Control and Freedom | 1 | "Llegué"/"Inicié" irreversible on one tap; no contact central / no-show path |
| 4 | Consistency and Standards | 3 | Tokens reused; 44dp buttons vs 52dp theme; warning color for normal en_camino |
| 5 | Error Prevention | 2 | Double-tap window after _run; "Cobré" also reachable from historial; "Voy en camino" days ahead |
| 6 | Recognition Rather Than Recall | 3 | Central notes / flight number at bottom of Recorrido card |
| 7 | Flexibility and Efficiency | 2 | Pick Maps/Waze each time; no wakelock; no proximity hint |
| 8 | Aesthetic and Minimalist Design | 2 | Five equal-weight cards in every step; payment shown throughout |
| 9 | Error Recovery | 2 | Refresh error replaces loaded trip with ErrorState; navigateTo failure silent |
| 10 | Help and Documentation | 1 | No call-central / help anywhere |
| **Total** | | **21/40** | **Acceptable** |

## Priority issues
1. [P1] Cobro hidden at the moment of charging: finalizado bottom bar = "Volver", "Cobré" below map/Recorrido/Pago/Tiempos (active_service_screen.dart:168-176, 252-261). Fix: sticky bar shows amount + "Cobré S/ xx" until cobrado; hide map/nav; keep title. layout + clarify.
2. [P1] Not resilient to bad signal: detalleAsync.when (:129) swaps loaded trip for ErrorState on failed refresh; double-tap window (_busy=false right after invalidate, :72-76, old button re-enabled while reloading); navigateTo bool ignored (:111-114). harden.
3. [P1] Not glanceable / night: step shown as 12sp badge + 4dp bar; passenger name is the biggest text; Google map no dark style; light-mode badge contrast llego 3.64, en_camino 2.12, finalizado 2.33, cancelado 4.03 (<4.5); nav buttons 44dp (:226), dialog 44dp (:97), retry 44dp (state_views.dart:126). typeset + adapt + bolder.
4. [P1] No exit / undo: one-tap irreversible state changes, no "Llamar a la central", no no-show. harden.
5. [P2] Driver pay "Recibes S/ xx" visible to passenger throughout; central notes buried. distill.

## Detector / static evidence
- impeccable detect: [] exit 0 (Dart not covered).
- 0 hard-coded colors / fontSize in target; AppColors.ruta + hueAzure in route_map; 3 hard-coded colors in osm_route_map.
- 0 Semantics/tooltip; AppButton loading state has no accessible label; step bar no Semantics.
- textMuted light 2.34–2.58 on bg/surface; empty step segment 1.10; borders 1.24.
- 0 uses of MediaQuery.disableAnimations in lib/.

## Persona red flags
- Conductor al volante: destination not above fold; central notes at bottom; confirmation only a label change; white map at night; passenger sees driver pay.
- Casey: 220dp map with EagerGestureRecognizer steals scroll; screen sleeps; Maps/Waze choice every trip.
- Sam: badge relies on color & fails AA light; step bar unlabeled; "Google Maps" wraps at 1.3x; 44dp targets.
- Riley: double-tap re-sends state; Cobré from historial; refresh error wipes screen.

## Questions
- Full-screen "moment card" per state instead of five stacked cards?
- Passenger-facing cobro mode (big amount, no driver pay)?
- Confirm GPS-detected arrival instead of manual "Llegué"?
