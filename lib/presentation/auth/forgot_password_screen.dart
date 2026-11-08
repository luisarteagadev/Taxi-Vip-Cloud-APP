import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:taxivip_driver/core/theme/app_spacing.dart';
import 'package:taxivip_driver/presentation/widgets/ui/app_button.dart';
import 'package:taxivip_driver/presentation/widgets/ui/app_snackbar.dart';
import 'package:taxivip_driver/providers/auth_providers.dart';

/// "¿Olvidaste tu contraseña?" en dos pasos: el correo de la cuenta y luego
/// el código de 6 dígitos que llega a ese correo junto con la contraseña
/// nueva. Lo resuelve el backend (`/auth/recuperar`), igual que en el panel.
class ForgotPasswordScreen extends ConsumerStatefulWidget {
  const ForgotPasswordScreen({super.key});

  @override
  ConsumerState<ForgotPasswordScreen> createState() =>
      _ForgotPasswordScreenState();
}

class _ForgotPasswordScreenState extends ConsumerState<ForgotPasswordScreen> {
  final _formCorreo = GlobalKey<FormState>();
  final _formCodigo = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  final _codigoController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmacionController = TextEditingController();

  bool _codigoEnviado = false;
  bool _mostrarPassword = false;
  int _restante = 0;
  Timer? _reloj;

  @override
  void dispose() {
    _reloj?.cancel();
    _emailController.dispose();
    _codigoController.dispose();
    _passwordController.dispose();
    _confirmacionController.dispose();
    super.dispose();
  }

  String get _email => _emailController.text.trim();

  void _esperar(int segundos) {
    _reloj?.cancel();
    setState(() => _restante = segundos);
    _reloj = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) return;
      setState(() => _restante = _restante > 0 ? _restante - 1 : 0);
      if (_restante == 0) timer.cancel();
    });
  }

  Future<void> _pedirCodigo({bool reenvio = false}) async {
    if (!reenvio && !_formCorreo.currentState!.validate()) return;
    FocusScope.of(context).unfocus();
    final segundos = await ref
        .read(authControllerProvider.notifier)
        .solicitarCodigoRecuperacion(_email);
    if (segundos == null || !mounted) return;
    setState(() => _codigoEnviado = true);
    _esperar(segundos);
    if (reenvio) {
      showAppSnackBar(
        context,
        'Si el correo tiene una cuenta, te enviamos otro código.',
      );
    }
  }

  Future<void> _cambiar() async {
    if (!_formCodigo.currentState!.validate()) return;
    FocusScope.of(context).unfocus();
    final cambiada = await ref
        .read(authControllerProvider.notifier)
        .cambiarContrasena(
          email: _email,
          codigo: _codigoController.text.trim(),
          password: _passwordController.text,
        );
    if (!cambiada || !mounted) return;
    showAppSnackBar(
      context,
      'Listo: tu contraseña cambió. Ingresa con la nueva.',
      type: SnackType.success,
    );
    context.pop();
  }

  void _otroCorreo() {
    _reloj?.cancel();
    _codigoController.clear();
    _passwordController.clear();
    _confirmacionController.clear();
    setState(() {
      _codigoEnviado = false;
      _restante = 0;
    });
  }

  @override
  Widget build(BuildContext context) {
    final isLoading = ref.watch(authControllerProvider).isLoading;

    ref.listen<AsyncValue<void>>(authControllerProvider, (previous, next) {
      final error = next.error;
      if (error != null) {
        showAppSnackBar(context, mapAuthError(error), type: SnackType.error);
      }
    });

    return Scaffold(
      appBar: AppBar(title: const Text('Recuperar contraseña')),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(AppSpacing.xl),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: AnimatedSwitcher(
                duration: AppDurations.normal,
                child: _codigoEnviado
                    ? _pasoCodigo(isLoading)
                    : _pasoCorreo(isLoading),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _pasoCorreo(bool isLoading) {
    final textTheme = Theme.of(context).textTheme;
    return Form(
      key: _formCorreo,
      child: Column(
        key: const ValueKey('correo'),
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text('¿Olvidaste tu contraseña?', style: textTheme.titleLarge),
          const SizedBox(height: AppSpacing.xs),
          Text(
            'Ingresa el correo con el que inicias sesión y te enviaremos un '
            'código para crear una contraseña nueva.',
            style: textTheme.bodyMedium,
          ),
          const SizedBox(height: AppSpacing.xl),
          TextFormField(
            controller: _emailController,
            enabled: !isLoading,
            keyboardType: TextInputType.emailAddress,
            autofillHints: const [AutofillHints.email],
            decoration: const InputDecoration(
              labelText: 'Correo',
              hintText: 'tucorreo@ejemplo.com',
              prefixIcon: Icon(Icons.mail_outline_rounded),
            ),
            validator: (value) {
              if (value == null || value.trim().isEmpty) {
                return 'Ingresa tu correo.';
              }
              if (!value.contains('@')) return 'Ingresa un correo válido.';
              return null;
            },
            onFieldSubmitted: (_) => _pedirCodigo(),
          ),
          const SizedBox(height: AppSpacing.lg),
          AppButton.primary(
            label: 'Enviar código',
            loading: isLoading,
            onPressed: _pedirCodigo,
          ),
        ],
      ),
    );
  }

  Widget _pasoCodigo(bool isLoading) {
    final textTheme = Theme.of(context).textTheme;
    return Form(
      key: _formCodigo,
      child: Column(
        key: const ValueKey('codigo'),
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text('Revisa tu correo', style: textTheme.titleLarge),
          const SizedBox(height: AppSpacing.xs),
          Text(
            'Si $_email tiene una cuenta, le enviamos un código de 6 dígitos. '
            'Vence en 15 minutos; si no lo ves, revisa la carpeta de spam.',
            style: textTheme.bodyMedium,
          ),
          const SizedBox(height: AppSpacing.xl),
          TextFormField(
            controller: _codigoController,
            enabled: !isLoading,
            keyboardType: TextInputType.number,
            autofillHints: const [AutofillHints.oneTimeCode],
            inputFormatters: [
              FilteringTextInputFormatter.digitsOnly,
              LengthLimitingTextInputFormatter(6),
            ],
            decoration: const InputDecoration(
              labelText: 'Código de 6 dígitos',
              prefixIcon: Icon(Icons.pin_outlined),
            ),
            validator: (value) => value == null || value.trim().length != 6
                ? 'Ingresa los 6 dígitos.'
                : null,
          ),
          const SizedBox(height: AppSpacing.md),
          TextFormField(
            controller: _passwordController,
            enabled: !isLoading,
            obscureText: !_mostrarPassword,
            autofillHints: const [AutofillHints.newPassword],
            decoration: InputDecoration(
              labelText: 'Contraseña nueva',
              helperText: 'Mínimo 8 caracteres.',
              prefixIcon: const Icon(Icons.lock_outline_rounded),
              suffixIcon: IconButton(
                icon: Icon(
                  _mostrarPassword
                      ? Icons.visibility_off_outlined
                      : Icons.visibility_outlined,
                ),
                onPressed: () =>
                    setState(() => _mostrarPassword = !_mostrarPassword),
              ),
            ),
            validator: (value) => value == null || value.length < 8
                ? 'Mínimo 8 caracteres.'
                : null,
          ),
          const SizedBox(height: AppSpacing.md),
          TextFormField(
            controller: _confirmacionController,
            enabled: !isLoading,
            obscureText: !_mostrarPassword,
            decoration: const InputDecoration(
              labelText: 'Repite la contraseña nueva',
              prefixIcon: Icon(Icons.lock_outline_rounded),
            ),
            validator: (value) => value != _passwordController.text
                ? 'Las contraseñas no coinciden.'
                : null,
            onFieldSubmitted: (_) => _cambiar(),
          ),
          const SizedBox(height: AppSpacing.lg),
          AppButton.primary(
            label: 'Cambiar contraseña',
            loading: isLoading,
            onPressed: _cambiar,
          ),
          const SizedBox(height: AppSpacing.sm),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              TextButton(
                onPressed: _restante > 0 || isLoading
                    ? null
                    : () => _pedirCodigo(reenvio: true),
                child: Text(
                  _restante > 0
                      ? 'Reenviar código ($_restante s)'
                      : 'Reenviar código',
                ),
              ),
              TextButton(
                onPressed: isLoading ? null : _otroCorreo,
                child: const Text('Usar otro correo'),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
