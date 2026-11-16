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

/// `true` si la contraseña la puso el administrador y todavía no la cambió
/// (`usuarios.debe_cambiar_contrasena`, migración 40 del backend). El router
/// lo escucha: mientras sea `true` solo se ve la pantalla para cambiarla.
final mustChangePasswordProvider = Provider<ValueNotifier<bool>>((ref) {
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

/// Lee si la cuenta debe cambiar su contraseña. Si la columna aún no existe
/// (migración 40 sin ejecutar) o falla, no se le exige.
Future<void> checkMustChangePassword(
  SupabaseClient client,
  ValueNotifier<bool> mustChange,
) async {
  final userId = client.auth.currentUser?.id;
  if (userId == null) return;
  try {
    final fila = await client
        .from('usuarios')
        .select('debe_cambiar_contrasena')
        .eq('id', userId)
        .maybeSingle();
    mustChange.value = fila?['debe_cambiar_contrasena'] == true;
  } on Object {
    mustChange.value = false;
  }
}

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
      await checkMustChangePassword(
        client,
        ref.read(mustChangePasswordProvider),
      );
      await verifyConductorAccess(client, ref.read(accessGrantedProvider));
    });
  }

  /// Cambia la contraseña que puso el administrador por una propia. Devuelve
  /// si se cambió (el error queda en [state]).
  Future<bool> cambiarContrasenaInicial({
    required String actual,
    required String nueva,
  }) async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(
      () => ref
          .read(backendApiProvider)
          .cambiarContrasena(actual: actual, nueva: nueva),
    );
    if (state.hasError) return false;
    ref.read(mustChangePasswordProvider).value = false;
    return true;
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
