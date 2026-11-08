import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:taxivip_driver/services/backend_api.dart';
import 'package:taxivip_driver/services/push_service.dart';
import 'package:taxivip_driver/services/supabase_client.dart';

/// Roles (`usuarios.rol_id`) que pueden entrar a la app del conductor.
const allowedRolIds = {3};

/// El usuario se autenticó, pero su rol no le permite usar esta app.
class AccessDeniedException implements Exception {
  const AccessDeniedException();
}

/// El usuario es conductor, pero su cuenta (`usuarios.estado`) no está activa.
class AccountDisabledException implements Exception {
  const AccountDisabledException();
}

/// `true` cuando hay sesión y ya se verificó que el rol está permitido.
/// El router lo escucha para decidir si deja pasar a las rutas protegidas.
final accessGrantedProvider = Provider<ValueNotifier<bool>>((ref) {
  final notifier = ValueNotifier(false);
  final subscription = ref
      .watch(supabaseClientProvider)
      .auth
      .onAuthStateChange
      .listen((data) {
        if (data.session == null) notifier.value = false;
      });
  ref.onDispose(() {
    unawaited(subscription.cancel());
    notifier.dispose();
  });
  return notifier;
});

/// Verifica en `public.usuarios` que el usuario autenticado tenga un rol
/// permitido ([allowedRolIds]) y la cuenta activa.
/// Si no, cierra la sesión y lanza [AccessDeniedException] o
/// [AccountDisabledException].
Future<void> verifyConductorAccess(
  SupabaseClient client,
  ValueNotifier<bool> accessGranted,
) async {
  final userId = client.auth.currentUser?.id;
  if (userId == null) {
    throw StateError('No hay una sesión activa.');
  }

  final usuario = await client
      .from('usuarios')
      .select('rol_id, estado')
      .eq('id', userId)
      .maybeSingle();

  if (!allowedRolIds.contains(usuario?['rol_id'])) {
    await client.auth.signOut();
    throw const AccessDeniedException();
  }
  if (usuario?['estado'] != 'activo') {
    await client.auth.signOut();
    throw const AccountDisabledException();
  }
  accessGranted.value = true;
}

/// Controla las acciones de autenticación (login, logout, recuperación de
/// contraseña) y expone su estado de carga/error para la UI.
class AuthController extends AsyncNotifier<void> {
  @override
  Future<void> build() async {}

  Future<void> signIn({required String email, required String password}) async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(() async {
      final client = ref.read(supabaseClientProvider);
      await client.auth.signInWithPassword(
        email: email,
        password: password,
      );
      await verifyConductorAccess(client, ref.read(accessGrantedProvider));
    });
  }

  /// Pide el código de 6 dígitos para cambiar la contraseña (lo envía el
  /// backend desde el correo de la empresa). Devuelve en cuántos segundos se
  /// puede pedir otro, o null si hubo un error (queda en [state]).
  Future<int?> solicitarCodigoRecuperacion(String email) async {
    int? reenvioEn;
    state = const AsyncLoading();
    state = await AsyncValue.guard(() async {
      reenvioEn = await ref
          .read(backendApiProvider)
          .solicitarRecuperacion(email);
    });
    return reenvioEn;
  }

  /// Cambia la contraseña con el código. Devuelve si se cambió.
  Future<bool> cambiarContrasena({
    required String email,
    required String codigo,
    required String password,
  }) async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(
      () => ref
          .read(backendApiProvider)
          .confirmarRecuperacion(
            correo: email,
            codigo: codigo,
            password: password,
          ),
    );
    return !state.hasError;
  }

  Future<void> signOut() async {
    // Antes de cerrar la sesión: el backend la pide para soltar el celular.
    await ref.read(pushServiceProvider).olvidarCelular();
    await ref.read(supabaseClientProvider).auth.signOut();
  }
}

final authControllerProvider = AsyncNotifierProvider<AuthController, void>(
  AuthController.new,
);

/// Traduce errores de Supabase Auth a mensajes claros para el conductor.
String mapAuthError(Object error) {
  if (error is AccessDeniedException) {
    return 'Tu cuenta no tiene acceso a esta app.';
  }
  if (error is AccountDisabledException) {
    return 'Tu cuenta está deshabilitada. Comunícate con la central.';
  }
  if (error is BackendException) return error.mensaje;
  if (error is AuthException) {
    switch (error.message) {
      case 'Invalid login credentials':
        return 'Correo o contraseña incorrectos.';
      case 'Email not confirmed':
        return 'Debes confirmar tu correo antes de iniciar sesión.';
      default:
        return error.message;
    }
  }
  return 'Ocurrió un error. Verifica tu conexión e intenta nuevamente.';
}
