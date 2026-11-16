import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:taxivip_driver/core/theme/app_spacing.dart';
import 'package:taxivip_driver/presentation/widgets/ui/app_button.dart';
import 'package:taxivip_driver/presentation/widgets/ui/app_snackbar.dart';
import 'package:taxivip_driver/providers/auth_providers.dart';

/// Primer ingreso con la contraseña que puso el administrador (llegó por
/// correo): el router no deja ver nada más hasta cambiarla por una propia.
/// Lo resuelve el backend (`POST /auth/cambiar-contrasena`), igual que en el
/// panel.
class ChangePasswordScreen extends ConsumerStatefulWidget {
  const ChangePasswordScreen({super.key});

  @override
  ConsumerState<ChangePasswordScreen> createState() =>
      _ChangePasswordScreenState();
}

class _ChangePasswordScreenState extends ConsumerState<ChangePasswordScreen> {
  final _form = GlobalKey<FormState>();
  final _actualController = TextEditingController();
  final _nuevaController = TextEditingController();
  final _confirmacionController = TextEditingController();
  bool _mostrar = false;

  @override
  void dispose() {
    _actualController.dispose();
    _nuevaController.dispose();
    _confirmacionController.dispose();
    super.dispose();
  }

  Future<void> _guardar() async {
    if (!(_form.currentState?.validate() ?? false)) return;
    final listo = await ref
        .read(authControllerProvider.notifier)
        .cambiarContrasenaInicial(
          actual: _actualController.text,
          nueva: _nuevaController.text,
        );
    if (!mounted || !listo) return;
    showAppSnackBar(
      context,
      'Listo, tu contraseña nueva quedó guardada.',
      type: SnackType.success,
    );
    context.go('/home');
  }

  @override
  Widget build(BuildContext context) {
    final isLoading = ref.watch(authControllerProvider).isLoading;
    final textTheme = Theme.of(context).textTheme;

    ref.listen<AsyncValue<void>>(authControllerProvider, (previous, next) {
      final error = next.error;
      if (error != null) {
        showAppSnackBar(context, mapAuthError(error), type: SnackType.error);
      }
    });

    final ojo = IconButton(
      icon: Icon(
        _mostrar ? Icons.visibility_off_outlined : Icons.visibility_outlined,
      ),
      onPressed: () => setState(() => _mostrar = !_mostrar),
    );

    return Scaffold(
      appBar: AppBar(
        title: const Text('Crea tu contraseña'),
        automaticallyImplyLeading: false,
      ),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(AppSpacing.xl),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: Form(
                key: _form,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      'Elige tu propia contraseña',
                      style: textTheme.titleLarge,
                    ),
                    const SizedBox(height: AppSpacing.xs),
                    Text(
                      'La contraseña que tienes la puso el administrador y te '
                      'llegó por correo. Por seguridad, cámbiala por una que '
                      'solo tú conozcas.',
                      style: textTheme.bodyMedium,
                    ),
                    const SizedBox(height: AppSpacing.xl),
                    TextFormField(
                      controller: _actualController,
                      enabled: !isLoading,
                      obscureText: !_mostrar,
                      autofillHints: const [AutofillHints.password],
                      decoration: const InputDecoration(
                        labelText: 'Contraseña actual (la del correo)',
                        prefixIcon: Icon(Icons.key_outlined),
                      ),
                      validator: (value) => value == null || value.isEmpty
                          ? 'Ingresa tu contraseña actual.'
                          : null,
                    ),
                    const SizedBox(height: AppSpacing.md),
                    TextFormField(
                      controller: _nuevaController,
                      enabled: !isLoading,
                      obscureText: !_mostrar,
                      autofillHints: const [AutofillHints.newPassword],
                      decoration: InputDecoration(
                        labelText: 'Contraseña nueva',
                        helperText: 'Mínimo 8 caracteres.',
                        prefixIcon: const Icon(Icons.lock_outline_rounded),
                        suffixIcon: ojo,
                      ),
                      validator: (value) {
                        if (value == null || value.length < 8) {
                          return 'Mínimo 8 caracteres.';
                        }
                        if (value == _actualController.text) {
                          return 'Debe ser distinta de la actual.';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: AppSpacing.md),
                    TextFormField(
                      controller: _confirmacionController,
                      enabled: !isLoading,
                      obscureText: !_mostrar,
                      decoration: const InputDecoration(
                        labelText: 'Repite la contraseña nueva',
                        prefixIcon: Icon(Icons.lock_outline_rounded),
                      ),
                      validator: (value) => value != _nuevaController.text
                          ? 'Las contraseñas no coinciden.'
                          : null,
                      onFieldSubmitted: (_) => _guardar(),
                    ),
                    const SizedBox(height: AppSpacing.lg),
                    AppButton.primary(
                      label: 'Guardar y entrar',
                      loading: isLoading,
                      onPressed: _guardar,
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    TextButton(
                      onPressed: isLoading
                          ? null
                          : () => ref
                                .read(authControllerProvider.notifier)
                                .signOut(),
                      child: const Text('Cerrar sesión'),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
