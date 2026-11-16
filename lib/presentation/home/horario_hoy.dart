import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:taxivip_driver/core/theme/app_colors.dart';
import 'package:taxivip_driver/core/theme/app_spacing.dart';
import 'package:taxivip_driver/data/models/horario.dart';
import 'package:taxivip_driver/presentation/widgets/ui/app_button.dart';
import 'package:taxivip_driver/presentation/widgets/ui/app_snackbar.dart';
import 'package:taxivip_driver/providers/auth_providers.dart';
import 'package:taxivip_driver/providers/horario_providers.dart';
import 'package:taxivip_driver/services/backend_api.dart';

/// Estado del conductor y su horario de hoy, en el Inicio. Reemplaza al
/// interruptor "Disponible" que no hacía nada: el estado lo calcula el backend
/// con su horario (y si está en un viaje), y el horario lo elige él una vez al
/// día; otro cambio ese día lo aprueba la central (migración 42).
class HorarioHoyCard extends ConsumerWidget {
  const HorarioHoyCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final horario = ref.watch(horarioHoyProvider);
    final textTheme = Theme.of(context).textTheme;

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.lg),
      child: horario.when(
        loading: () => const Padding(
          padding: EdgeInsets.symmetric(vertical: AppSpacing.md),
          child: LinearProgressIndicator(),
        ),
        error: (error, _) => Text(
          'No se pudo cargar tu horario. Desliza hacia abajo para reintentar.',
          style: textTheme.bodySmall,
        ),
        data: (h) => _Contenido(horario: h),
      ),
    );
  }
}

class _Contenido extends ConsumerWidget {
  const _Contenido({required this.horario});

  final HorarioHoy horario;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final textTheme = Theme.of(context).textTheme;
    final palette = context.palette;
    final h = horario;

    final (titulo, color) = switch (h.estado) {
      _ when !h.habilitado => ('Deshabilitado', palette.textMuted),
      'disponible' => ('Disponible', palette.success),
      'ocupado' => ('En un viaje', palette.info),
      _ => ('Fuera de tu horario', palette.textMuted),
    };
    final pendiente = h.pendiente;
    final respuesta = h.ultimaRespuesta;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            // Marca de estado: cuadro lleno si recibe servicios.
            Container(
              width: 12,
              height: 12,
              decoration: BoxDecoration(
                color: h.estado == 'fuera_de_horario' || !h.habilitado
                    ? null
                    : color,
                border: h.estado == 'fuera_de_horario' || !h.habilitado
                    ? Border.all(color: color, width: 2)
                    : null,
              ),
            ),
            const SizedBox(width: AppSpacing.sm),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(titulo, style: textTheme.headlineSmall),
                  const SizedBox(height: 2),
                  Text(
                    'Última ubicación: '
                    '${_haceCuanto(h.ubicacionActualizadaEn)}',
                    style: textTheme.bodySmall,
                  ),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.md),
        Text(
          'TU HORARIO DE HOY',
          style: textTheme.labelSmall?.copyWith(color: palette.textSecondary),
        ),
        const SizedBox(height: AppSpacing.xxs),
        Text(
          h.actual?.texto ?? 'Sin horario asignado',
          style: textTheme.titleMedium,
        ),
        if (!h.eligioHoy) ...[
          const SizedBox(height: AppSpacing.xs),
          Text(
            'Elige tu horario de hoy. Solo puedes elegirlo una vez al día; '
            'después, cualquier cambio lo aprueba la central.',
            style: textTheme.bodySmall,
          ),
        ],
        if (pendiente != null) ...[
          const SizedBox(height: AppSpacing.sm),
          _Nota(
            icono: Icons.hourglass_top_rounded,
            color: palette.warning,
            texto:
                'Pediste cambiar a ${pendiente.texto}. Espera la aprobación '
                'de la central.',
          ),
        ] else if (respuesta != null && respuesta.estado == 'rechazado') ...[
          const SizedBox(height: AppSpacing.sm),
          _Nota(
            icono: Icons.block_rounded,
            color: palette.textSecondary,
            texto: respuesta.comentario == null
                ? 'La central no aprobó el cambio a ${respuesta.texto}.'
                : 'La central no aprobó el cambio a ${respuesta.texto}: '
                      '${respuesta.comentario}',
          ),
        ],
        const SizedBox(height: AppSpacing.md),
        if (pendiente != null)
          AppButton.secondary(
            label: 'Cancelar pedido de cambio',
            onPressed: () => unawaited(_cancelarPedido(context, ref)),
          )
        else if (h.eligioHoy)
          AppButton.secondary(
            label: 'Pedir cambio de horario',
            onPressed: () => unawaited(_abrirSelector(context, ref, h)),
          )
        else
          AppButton.primary(
            label: 'Elegir mi horario',
            onPressed: () => unawaited(_abrirSelector(context, ref, h)),
          ),
      ],
    );
  }

  static String _haceCuanto(DateTime? fecha) {
    if (fecha == null) return '—';
    final minutos = DateTime.now().difference(fecha).inMinutes;
    if (minutos < 1) return 'hace un momento';
    if (minutos < 60) return 'hace $minutos min';
    final horas = minutos ~/ 60;
    return horas < 24 ? 'hace $horas h' : 'hace más de un día';
  }

  Future<void> _cancelarPedido(BuildContext context, WidgetRef ref) async {
    try {
      await ref.read(backendApiProvider).cancelarPedidoHorario();
      if (context.mounted) {
        showAppSnackBar(context, 'Listo, retiraste tu pedido de cambio.');
      }
    } on Object catch (error) {
      if (context.mounted) {
        showAppSnackBar(context, mapAuthError(error), type: SnackType.error);
      }
    }
    ref.invalidate(horarioHoyProvider);
  }

  Future<void> _abrirSelector(
    BuildContext context,
    WidgetRef ref,
    HorarioHoy h,
  ) async {
    final resultado = await showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (_) => _SelectorHorario(horario: h),
    );
    if (resultado == null || !context.mounted) return;
    showAppSnackBar(
      context,
      switch (resultado) {
        'pendiente' =>
          'Enviamos tu pedido a la central. Te avisaremos cuando lo apruebe.',
        'sin_cambios' => 'Ese ya es tu horario.',
        _ => 'Listo, ese es tu horario de hoy.',
      },
      type: resultado == 'aplicado' ? SnackType.success : SnackType.info,
    );
    ref.invalidate(horarioHoyProvider);
  }
}

class _Nota extends StatelessWidget {
  const _Nota({required this.icono, required this.color, required this.texto});

  final IconData icono;
  final Color color;
  final String texto;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icono, size: 18, color: color),
        const SizedBox(width: AppSpacing.xs),
        Expanded(
          child: Text(texto, style: Theme.of(context).textTheme.bodyMedium),
        ),
      ],
    );
  }
}

/// Hoja para elegir: un turno estándar o uno personalizado. Si ya eligió hoy,
/// pide el motivo y avisa que lo aprueba la central. Devuelve el resultado
/// del backend (`aplicado`, `pendiente` o `sin_cambios`).
class _SelectorHorario extends ConsumerStatefulWidget {
  const _SelectorHorario({required this.horario});

  final HorarioHoy horario;

  @override
  ConsumerState<_SelectorHorario> createState() => _SelectorHorarioState();
}

class _SelectorHorarioState extends ConsumerState<_SelectorHorario> {
  /// Turno elegido, o null si es personalizado.
  int? _turno;
  bool _personalizado = false;
  TimeOfDay? _inicio;
  TimeOfDay? _fin;
  final _motivoController = TextEditingController();
  bool _enviando = false;

  @override
  void initState() {
    super.initState();
    final actual = widget.horario.actual;
    if (actual == null) {
      _turno = widget.horario.turnos.firstOrNull?.id;
    } else if (actual.personalizado) {
      _personalizado = true;
      _inicio = _aHora(actual.inicio);
      _fin = _aHora(actual.fin);
    } else {
      _turno = actual.turno;
    }
  }

  @override
  void dispose() {
    _motivoController.dispose();
    super.dispose();
  }

  static TimeOfDay? _aHora(String texto) {
    final partes = texto.split(':');
    if (partes.length < 2) return null;
    final h = int.tryParse(partes[0]);
    final m = int.tryParse(partes[1]);
    return h == null || m == null ? null : TimeOfDay(hour: h, minute: m);
  }

  static String _texto(TimeOfDay? t) => t == null
      ? '--:--'
      : '${t.hour.toString().padLeft(2, '0')}:'
            '${t.minute.toString().padLeft(2, '0')}';

  Future<void> _elegirHora({required bool inicio}) async {
    final elegida = await showTimePicker(
      context: context,
      initialTime:
          (inicio ? _inicio : _fin) ??
          TimeOfDay(hour: inicio ? 8 : 16, minute: 0),
      helpText: inicio ? 'Hora de inicio' : 'Hora de fin',
    );
    if (elegida == null) return;
    setState(() => inicio ? _inicio = elegida : _fin = elegida);
  }

  String? get _error {
    if (!_personalizado) return _turno == null ? 'Elige un turno.' : null;
    if (_inicio == null || _fin == null) {
      return 'Elige la hora de inicio y de fin.';
    }
    if (_inicio == _fin) {
      return 'La hora de inicio y la de fin deben ser distintas.';
    }
    return null;
  }

  Future<void> _confirmar() async {
    final error = _error;
    if (error != null) {
      showAppSnackBar(context, error, type: SnackType.error);
      return;
    }
    setState(() => _enviando = true);
    try {
      final motivo = _motivoController.text.trim();
      final resultado = await ref
          .read(backendApiProvider)
          .elegirHorario(
            turno: _personalizado ? null : _turno,
            horaInicio: _personalizado ? _texto(_inicio) : null,
            horaFin: _personalizado ? _texto(_fin) : null,
            motivo: motivo.isEmpty ? null : motivo,
          );
      if (mounted) Navigator.of(context).pop(resultado);
    } on Object catch (e) {
      if (!mounted) return;
      setState(() => _enviando = false);
      showAppSnackBar(context, mapAuthError(e), type: SnackType.error);
    }
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final esCambio = widget.horario.eligioHoy;
    final cruza =
        _personalizado &&
        _inicio != null &&
        _fin != null &&
        (_fin!.hour * 60 + _fin!.minute) <
            (_inicio!.hour * 60 + _inicio!.minute);

    return Padding(
      padding: EdgeInsets.only(
        left: AppSpacing.xl,
        right: AppSpacing.xl,
        bottom: MediaQuery.viewInsetsOf(context).bottom + AppSpacing.xl,
      ),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              esCambio ? 'Pedir cambio de horario' : 'Elige tu horario de hoy',
              style: textTheme.titleLarge,
            ),
            const SizedBox(height: AppSpacing.xs),
            Text(
              esCambio
                  ? 'Ya elegiste tu horario hoy: este cambio lo tiene que '
                        'aprobar un operador de la central.'
                  : 'Solo puedes elegirlo una vez al día. Después, cualquier '
                        'cambio lo aprueba la central.',
              style: textTheme.bodyMedium,
            ),
            const SizedBox(height: AppSpacing.md),
            RadioGroup<String>(
              groupValue: _personalizado ? 'p' : 't$_turno',
              onChanged: (valor) => setState(() {
                if (valor == 'p') {
                  _personalizado = true;
                } else if (valor != null) {
                  _personalizado = false;
                  _turno = int.tryParse(valor.substring(1));
                }
              }),
              child: Column(
                children: [
                  for (final t in widget.horario.turnos)
                    RadioListTile<String>(
                      value: 't${t.id}',
                      contentPadding: EdgeInsets.zero,
                      title: Text('Turno ${t.nombre}'),
                      subtitle: Text('${t.inicio} – ${t.fin}'),
                    ),
                  const RadioListTile<String>(
                    value: 'p',
                    contentPadding: EdgeInsets.zero,
                    title: Text('Personalizado'),
                    subtitle: Text('Tú eliges la hora de inicio y de fin'),
                  ),
                ],
              ),
            ),
            if (_personalizado) ...[
              const SizedBox(height: AppSpacing.xs),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      icon: const Icon(Icons.schedule_rounded),
                      label: Text('Desde ${_texto(_inicio)}'),
                      onPressed: () => unawaited(_elegirHora(inicio: true)),
                    ),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(
                    child: OutlinedButton.icon(
                      icon: const Icon(Icons.schedule_rounded),
                      label: Text('Hasta ${_texto(_fin)}'),
                      onPressed: () => unawaited(_elegirHora(inicio: false)),
                    ),
                  ),
                ],
              ),
              if (cruza) ...[
                const SizedBox(height: AppSpacing.xs),
                Text(
                  'Termina al día siguiente (cruza la medianoche).',
                  style: textTheme.bodySmall,
                ),
              ],
            ],
            if (esCambio) ...[
              const SizedBox(height: AppSpacing.md),
              TextField(
                controller: _motivoController,
                maxLength: 200,
                decoration: const InputDecoration(
                  labelText: 'Motivo (opcional)',
                  hintText: 'Ej.: tengo una cita médica en la mañana',
                ),
              ),
            ],
            const SizedBox(height: AppSpacing.md),
            AppButton.primary(
              label: esCambio ? 'Enviar pedido' : 'Confirmar horario',
              loading: _enviando,
              onPressed: () => unawaited(_confirmar()),
            ),
          ],
        ),
      ),
    );
  }
}
