import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:taxivip_driver/core/theme/app_colors.dart';
import 'package:taxivip_driver/core/theme/app_spacing.dart';
import 'package:taxivip_driver/core/theme/app_text_styles.dart';
import 'package:taxivip_driver/presentation/widgets/ui/app_button.dart';
import 'package:taxivip_driver/presentation/widgets/ui/app_snackbar.dart';
import 'package:taxivip_driver/providers/panico_providers.dart';
import 'package:url_launcher/url_launcher.dart';

/// Botón de pánico para la barra superior. Un toque abre una cuenta
/// regresiva de 3 s a pantalla completa con un botón grande para cancelar
/// (por si se rozó en el soporte); si no se cancela, se envía la alerta.
///
/// Con la alerta enviada queda en rojo lleno ("ALERTA ACTIVA") en todas las
/// pantallas; tocarlo entonces muestra el detalle.
class PanicButton extends ConsumerStatefulWidget {
  const PanicButton({this.servicioId, super.key});

  /// Servicio que se está viendo; sin él se usa el viaje en marcha.
  final String? servicioId;

  @override
  ConsumerState<PanicButton> createState() => _PanicButtonState();
}

class _PanicButtonState extends ConsumerState<PanicButton>
    with SingleTickerProviderStateMixin {
  /// Rojo de emergencia con tinta blanca en ambos modos (como la cuenta
  /// regresiva): el rojo del tema oscuro lleva tinta negra.
  static const Color _rojo = AppColors.error;
  static const Color _tinta = Colors.white;

  /// Parpadeo del punto de "ALERTA ACTIVA".
  late final AnimationController _pulso = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 600),
    lowerBound: 0.35,
  )..value = 1;

  /// Esta instancia disparó la alerta: muestra el resultado (las demás
  /// pantallas del stack solo cambian de color).
  bool _disparoAqui = false;

  @override
  void dispose() {
    _pulso.dispose();
    super.dispose();
  }

  Future<void> _onTap() async {
    final estado = ref.read(panicoProvider);
    if (estado is! PanicoInactivo) {
      _mostrarDetalle(estado);
      return;
    }
    unawaited(HapticFeedback.mediumImpact());
    final enviar = await showGeneralDialog<bool>(
      context: context,
      barrierColor: Colors.transparent,
      transitionDuration: AppDurations.fast,
      pageBuilder: (_, _, _) => const _CuentaRegresiva(),
    );
    if (enviar != true || !mounted) return;
    unawaited(HapticFeedback.heavyImpact());
    _disparoAqui = true;
    unawaited(
      ref.read(panicoProvider.notifier).disparar(servicioId: widget.servicioId),
    );
  }

  void _mostrarDetalle(PanicoEstado estado) {
    if (estado is PanicoEnviando || estado is PanicoInactivo) return;
    unawaited(
      showModalBottomSheet<void>(
        context: context,
        showDragHandle: true,
        builder: (_) => _DetalleAlerta(servicioId: widget.servicioId),
      ),
    );
  }

  /// El punto parpadea solo con la alerta activa y si el sistema no pide
  /// reducir animaciones.
  void _actualizarPulso(PanicoEstado estado) {
    final parpadea =
        estado is PanicoEnviado && !MediaQuery.disableAnimationsOf(context);
    if (parpadea && !_pulso.isAnimating) {
      unawaited(_pulso.repeat(reverse: true));
    } else if (!parpadea && _pulso.isAnimating) {
      _pulso
        ..stop()
        ..value = 1;
    }
  }

  @override
  Widget build(BuildContext context) {
    final estado = ref.watch(panicoProvider);
    ref.listen(panicoProvider, (anterior, siguiente) {
      if (!_disparoAqui || anterior is! PanicoEnviando) return;
      _disparoAqui = false;
      if (siguiente is PanicoEnviado) {
        unawaited(HapticFeedback.heavyImpact());
      }
      // El detalle muestra la hora o el error, y el 105 a la mano.
      _mostrarDetalle(siguiente);
    });
    _actualizarPulso(estado);

    // Si falló, la placa se invierte para no confundirse con el SOS normal.
    final fallido = estado is PanicoFallido;
    final fondo = fallido ? AppColors.plate : _rojo;
    final tinta = fallido ? _rojo : _tinta;
    final (etiqueta, semantica) = switch (estado) {
      PanicoInactivo() => ('SOS', 'Pánico: enviar alerta a la central.'),
      PanicoEnviando() => ('ENVIANDO', 'Enviando alerta de pánico.'),
      PanicoEnviado() => ('ALERTA ACTIVA', 'Alerta enviada. Ver detalle.'),
      PanicoFallido() => ('SIN ENVIAR', 'La alerta no se envió. Ver detalle.'),
    };

    return Semantics(
      button: true,
      label: semantica,
      excludeSemantics: true,
      child: GestureDetector(
        onTap: estado is PanicoEnviando ? null : () => unawaited(_onTap()),
        behavior: HitTestBehavior.opaque,
        // Zona táctil de 48 dp aunque la placa mida 36.
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.xs,
            vertical: 6,
          ),
          // Lámina de placa: fondo lleno y filete interior, como el botón
          // principal.
          child: AnimatedContainer(
            duration: AppDurations.normal,
            height: 36,
            padding: const EdgeInsets.all(2.5),
            decoration: BoxDecoration(
              color: fondo,
              borderRadius: AppRadius.smAll,
            ),
            child: DecoratedBox(
              decoration: BoxDecoration(
                border: Border.all(color: tinta, width: 1.2),
                borderRadius: BorderRadius.circular(AppRadius.sm - 1),
              ),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: AppSpacing.sm),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    switch (estado) {
                      PanicoEnviando() => SizedBox.square(
                        dimension: 14,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: tinta,
                        ),
                      ),
                      PanicoEnviado() => FadeTransition(
                        opacity: _pulso,
                        child: Container(
                          width: 8,
                          height: 8,
                          decoration: BoxDecoration(
                            color: tinta,
                            shape: BoxShape.circle,
                          ),
                        ),
                      ),
                      PanicoFallido() => Icon(
                        Icons.error_outline_rounded,
                        size: 18,
                        color: tinta,
                      ),
                      PanicoInactivo() => const SizedBox.shrink(),
                    },
                    if (estado is! PanicoInactivo)
                      const SizedBox(width: AppSpacing.xs),
                    Text(
                      etiqueta,
                      style:
                          AppTextStyles.caps(
                            Theme.of(context).textTheme.labelLarge,
                          )?.copyWith(
                            color: tinta,
                            fontWeight: FontWeight.w700,
                            letterSpacing: 1.4,
                          ),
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

/// Pantalla roja "Enviando alerta en 3… 2… 1" con un Cancelar grande. Cierra
/// con `true` al llegar a cero; con `false` (o atrás) si se cancela.
class _CuentaRegresiva extends StatefulWidget {
  const _CuentaRegresiva();

  @override
  State<_CuentaRegresiva> createState() => _CuentaRegresivaState();
}

class _CuentaRegresivaState extends State<_CuentaRegresiva>
    with SingleTickerProviderStateMixin {
  static const _segundos = 3;

  late final AnimationController _cuenta = AnimationController(
    vsync: this,
    duration: const Duration(seconds: _segundos),
  );
  int _restante = _segundos;

  @override
  void initState() {
    super.initState();
    _cuenta
      ..addListener(_tic)
      ..addStatusListener((status) {
        if (status == AnimationStatus.completed && mounted) {
          Navigator.of(context).pop(true);
        }
      });
    unawaited(_cuenta.forward());
  }

  /// Vibra en cada segundo que baja la cuenta.
  void _tic() {
    final restante = (_segundos - _cuenta.value * _segundos).ceil().clamp(
      1,
      _segundos,
    );
    if (restante != _restante) {
      setState(() => _restante = restante);
      unawaited(HapticFeedback.mediumImpact());
    }
  }

  @override
  void dispose() {
    _cuenta.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    // Rojo de emergencia del modo claro: con texto blanco encima se lee
    // también al sol.
    const rojo = AppColors.error;
    const tinta = Colors.white;

    return Material(
      color: rojo,
      child: SafeArea(
        child: Padding(
          padding: AppSpacing.page,
          child: Column(
            children: [
              const Spacer(),
              Text(
                'ENVIANDO ALERTA A LA CENTRAL EN',
                textAlign: TextAlign.center,
                style: AppTextStyles.caps(
                  theme.textTheme.labelLarge,
                )?.copyWith(color: tinta, letterSpacing: 1.6),
              ),
              const SizedBox(height: AppSpacing.xl),
              SizedBox.square(
                dimension: 184,
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    AnimatedBuilder(
                      animation: _cuenta,
                      builder: (context, _) => CircularProgressIndicator(
                        value: _cuenta.value,
                        strokeWidth: 8,
                        color: tinta,
                        backgroundColor: tinta.withValues(alpha: 0.25),
                      ),
                    ),
                    Center(
                      child: Semantics(
                        liveRegion: true,
                        label: 'Enviando alerta en $_restante',
                        excludeSemantics: true,
                        child: Text(
                          '$_restante',
                          style: AppTextStyles.plate(96, color: tinta),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.xl),
              Text(
                'Se enviará tu ubicación.',
                textAlign: TextAlign.center,
                style: theme.textTheme.bodyLarge?.copyWith(color: tinta),
              ),
              const Spacer(),
              // Lámina de placa: lo más visible de la pantalla es cancelar.
              SizedBox(
                height: 72,
                child: AppButton.primary(
                  label: 'Cancelar',
                  onPressed: () => Navigator.of(context).pop(false),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Hoja con el estado de la alerta: cuándo salió, o por qué no y cómo
/// reintentar. El 105 (policía) siempre a un toque.
class _DetalleAlerta extends ConsumerWidget {
  const _DetalleAlerta({required this.servicioId});

  final String? servicioId;

  static final _hora = DateFormat('HH:mm');

  Future<void> _llamar105(BuildContext context) async {
    final messenger = ScaffoldMessenger.of(context);
    final theme = Theme.of(context);
    final ok = await launchUrl(Uri(scheme: 'tel', path: '105'));
    if (!ok) {
      showAppSnackBarOn(
        messenger,
        theme,
        'No se pudo abrir el teléfono. Marca 105.',
        type: SnackType.error,
      );
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final estado = ref.watch(panicoProvider);
    final theme = Theme.of(context);
    final textTheme = theme.textTheme;
    final palette = context.palette;
    final notifier = ref.read(panicoProvider.notifier);

    final (titulo, mensaje) = switch (estado) {
      PanicoEnviado(:final enviadaEn) => (
        'Alerta enviada',
        'La central recibió tu ubicación a las ${_hora.format(enviadaEn)}.',
      ),
      PanicoFallido(:final mensaje) => ('No se pudo enviar la alerta', mensaje),
      PanicoEnviando() => ('Enviando alerta…', 'Obteniendo tu ubicación.'),
      PanicoInactivo() => ('Sin alerta activa', ''),
    };

    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.md,
          0,
          AppSpacing.md,
          AppSpacing.md,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'PÁNICO',
              style: AppTextStyles.caps(
                textTheme.labelSmall,
              )?.copyWith(color: theme.colorScheme.error),
            ),
            const SizedBox(height: AppSpacing.xxs),
            Text(titulo, style: textTheme.headlineSmall),
            if (mensaje.isNotEmpty) ...[
              const SizedBox(height: AppSpacing.xs),
              Text(
                mensaje,
                style: textTheme.bodyLarge?.copyWith(
                  color: palette.textSecondary,
                ),
              ),
            ],
            const SizedBox(height: AppSpacing.xl),
            if (estado is PanicoFallido || estado is PanicoEnviando) ...[
              AppButton.primary(
                label: 'Reintentar',
                loading: estado is PanicoEnviando,
                onPressed: () =>
                    unawaited(notifier.disparar(servicioId: servicioId)),
              ),
              const SizedBox(height: AppSpacing.sm),
            ],
            AppButton.secondary(
              label: 'Llamar al 105',
              icon: Icons.call_rounded,
              onPressed: () => unawaited(_llamar105(context)),
            ),
            if (estado is! PanicoEnviando) ...[
              const SizedBox(height: AppSpacing.xs),
              TextButton(
                onPressed: () {
                  notifier.ocultar();
                  Navigator.of(context).pop();
                },
                style: TextButton.styleFrom(minimumSize: const Size(0, 48)),
                child: Text(
                  estado is PanicoEnviado ? 'Ya estoy bien' : 'Descartar',
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
