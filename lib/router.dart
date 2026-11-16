import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:taxivip_driver/presentation/auth/change_password_screen.dart';
import 'package:taxivip_driver/presentation/auth/forgot_password_screen.dart';
import 'package:taxivip_driver/presentation/auth/login_screen.dart';
import 'package:taxivip_driver/presentation/earnings/earnings_screen.dart';
import 'package:taxivip_driver/presentation/history/history_screen.dart';
import 'package:taxivip_driver/presentation/home/home_screen.dart';
import 'package:taxivip_driver/presentation/profile/profile_screen.dart';
import 'package:taxivip_driver/presentation/services/active_service_screen.dart';
import 'package:taxivip_driver/presentation/services/services_screen.dart';
import 'package:taxivip_driver/presentation/services/trip_navigation_screen.dart';
import 'package:taxivip_driver/presentation/splash/splash_screen.dart';
import 'package:taxivip_driver/providers/auth_providers.dart';

final routerProvider = Provider<GoRouter>((ref) {
  final auth = Supabase.instance.client.auth;
  final accessGranted = ref.read(accessGrantedProvider);
  final mustChangePassword = ref.read(mustChangePasswordProvider);
  final refreshStream = _GoRouterRefreshStream(auth.onAuthStateChange);
  ref.onDispose(refreshStream.dispose);

  return GoRouter(
    initialLocation: '/splash',
    refreshListenable: Listenable.merge([
      refreshStream,
      accessGranted,
      mustChangePassword,
    ]),
    redirect: (context, state) {
      // Con sesión pero sin rol verificado todavía no se entra: evita que
      // un usuario sin rol de conductor vea el Home por un instante.
      final isAuthorized = auth.currentSession != null && accessGranted.value;
      final isSplash = state.matchedLocation == '/splash';
      final isAuthRoute =
          state.matchedLocation == '/login' ||
          state.matchedLocation == '/forgot-password';

      if (isSplash) return null;
      if (!isAuthorized && !isAuthRoute) return '/login';
      // Contraseña puesta por el administrador: primero se cambia.
      const cambio = '/cambiar-contrasena';
      if (isAuthorized && mustChangePassword.value) {
        return state.matchedLocation == cambio ? null : cambio;
      }
      if (isAuthorized && isAuthRoute) return '/home';
      return null;
    },
    routes: [
      GoRoute(
        path: '/splash',
        builder: (context, state) => const SplashScreen(),
      ),
      GoRoute(
        path: '/login',
        builder: (context, state) => const LoginScreen(),
      ),
      GoRoute(
        path: '/forgot-password',
        builder: (context, state) => const ForgotPasswordScreen(),
      ),
      GoRoute(
        path: '/cambiar-contrasena',
        builder: (context, state) => const ChangePasswordScreen(),
      ),
      GoRoute(
        path: '/home',
        builder: (context, state) => const HomeScreen(),
      ),
      GoRoute(
        path: '/services',
        builder: (context, state) => const ServicesScreen(),
      ),
      // Se abre con `push` (desde Servicios): el botón atrás vuelve a la lista.
      GoRoute(
        path: '/servicio/:id',
        builder: (context, state) =>
            ActiveServiceScreen(servicioId: state.pathParameters['id']!),
        routes: [
          // Navegación dentro de la app; devuelve `true` si el conductor
          // tocó la acción del momento ("Llegué", "Finalicé").
          GoRoute(
            path: 'navegar',
            builder: (context, state) =>
                TripNavigationScreen(servicioId: state.pathParameters['id']!),
          ),
        ],
      ),
      GoRoute(
        path: '/earnings',
        builder: (context, state) => const EarningsScreen(),
      ),
      GoRoute(
        path: '/history',
        builder: (context, state) => const HistoryScreen(),
      ),
      // Detalle de solo lectura de un servicio del historial (con `push`).
      GoRoute(
        path: '/historial/:id',
        builder: (context, state) => ActiveServiceScreen(
          servicioId: state.pathParameters['id']!,
          desdeHistorial: true,
        ),
      ),
      GoRoute(
        path: '/profile',
        builder: (context, state) => const ProfileScreen(),
      ),
    ],
  );
});

/// Notifica a go_router cuando cambia el estado de auth de Supabase,
/// para que `redirect` se re-evalúe en login/logout.
class _GoRouterRefreshStream extends ChangeNotifier {
  _GoRouterRefreshStream(Stream<AuthState> stream) {
    _subscription = stream.listen((_) => notifyListeners());
  }

  late final StreamSubscription<AuthState> _subscription;

  @override
  void dispose() {
    unawaited(_subscription.cancel());
    super.dispose();
  }
}
