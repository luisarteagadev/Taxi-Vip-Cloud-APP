import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:taxivip_driver/core/theme/app_colors.dart';
import 'package:taxivip_driver/core/theme/app_spacing.dart';
import 'package:taxivip_driver/core/theme/app_text_styles.dart';
import 'package:taxivip_driver/data/models/oferta.dart';
import 'package:taxivip_driver/presentation/widgets/ui/app_button.dart';
import 'package:taxivip_driver/presentation/widgets/ui/app_snackbar.dart';
import 'package:taxivip_driver/presentation/widgets/ui/route_stops.dart';
import 'package:taxivip_driver/presentation/widgets/ui/status_badge.dart';
import 'package:taxivip_driver/providers/ofertas_providers.dart';
import 'package:taxivip_driver/providers/servicios_providers.dart';
import 'package:taxivip_driver/services/backend_api.dart';

/// Las ofertas vigentes del conductor (como mucho una), para el Inicio y la
/// lista de Servicios. Sin ofertas no ocupa espacio.
class OfertasActivas extends ConsumerWidget {
  const OfertasActivas({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final ofertas = ref.watch(misOfertasProvider).value ?? const <Oferta>[];
    if (ofertas.isEmpty) return const SizedBox.shrink();

    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.md),
      child: Column(
        children: [
          for (final oferta in ofertas)
            OfertaCard(key: ValueKey(oferta.asignacionId), oferta: oferta),
        ],
      ),
    );
  }
}

/// Oferta de un servicio: recorrido, lo que recibe, el tiempo que le queda y
/// los botones para aceptarla o rechazarla.
class OfertaCard extends ConsumerStatefulWidget {
  const OfertaCard({required this.oferta, super.key});

  final Oferta oferta;

  @override
  ConsumerState<OfertaCard> createState() => _OfertaCardState();
}

class _OfertaCardState extends ConsumerState<OfertaCard> {
  static final _hora = DateFormat('HH:mm');
  static final _fecha = DateFormat('dd/MM');

  Timer? _reloj;
  Duration _queda = Duration.zero;

  /// Qué botón está esperando respuesta del servidor (null: ninguno).
  bool? _aceptando;

  @override
  void initState() {
    super.initState();
    _queda = _calcularQueda();
    _reloj = Timer.periodic(const Duration(seconds: 1), (_) => _tic());
  }

  @override
  void dispose() {
    _reloj?.cancel();
    super.dispose();
  }

  Duration _calcularQueda() {
    final queda = widget.oferta.venceEn.difference(DateTime.now());
    return queda.isNegative ? Duration.zero : queda;
  }

  void _tic() {
    if (!mounted) return;
    setState(() => _queda = _calcularQueda());
    if (_queda == Duration.zero) {
      // Venció: la central ya se la pasa al siguiente conductor.
      _reloj?.cancel();
      ref.invalidate(misOfertasProvider);
    }
  }

  Future<void> _responder({required bool aceptar}) async {
    if (_aceptando != null) return;
    setState(() => _aceptando = aceptar);
    final messenger = ScaffoldMessenger.of(context);
    final theme = Theme.of(context);
    final router = GoRouter.of(context);
    final api = ref.read(backendApiProvider);
    // La tarjeta puede desaparecer mientras responde el servidor (la lista se
    // refresca sola): después del await no se usa `ref`.
    final contenedor = ProviderScope.containerOf(context, listen: false);
    final servicioId = widget.oferta.servicio.id;

    try {
      if (aceptar) {
        await api.aceptarOferta(widget.oferta.asignacionId);
      } else {
        await api.rechazarOferta(widget.oferta.asignacionId);
      }
      contenedor
        ..invalidate(misOfertasProvider)
        ..invalidate(misServiciosProvider);
      showAppSnackBarOn(
        messenger,
        theme,
        aceptar
            ? '¡Servicio aceptado! El pasajero ya recibió tus datos.'
            : 'Oferta rechazada. Le llegará a otro conductor.',
        type: aceptar ? SnackType.success : SnackType.info,
      );
      if (aceptar) unawaited(router.push('/servicio/$servicioId'));
    } on BackendException catch (e) {
      // 409: venció o la tomó otro conductor.
      contenedor.invalidate(misOfertasProvider);
      showAppSnackBarOn(messenger, theme, e.mensaje, type: SnackType.error);
    } finally {
      if (mounted) setState(() => _aceptando = null);
    }
  }

  String get _cuentaRegresiva {
    final minutos = _queda.inMinutes;
    final segundos = _queda.inSeconds % 60;
    return '$minutos:${segundos.toString().padLeft(2, '0')}';
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final palette = context.palette;
    final s = widget.oferta.servicio;
    final fecha = s.fechaHoraRecojo;
    final tipo = s.tipoServicio;
    final pago = s.pagoConductor;
    final medio = s.medioPago;
    final observaciones = s.observaciones;
    final urgente = _queda.inSeconds <= 30;

    return Material(
      color: Theme.of(context).colorScheme.surface,
      shape: RoundedRectangleBorder(
        borderRadius: AppRadius.lgAll,
        side: BorderSide(color: palette.warning, width: 2),
      ),
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.md),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Icons.notifications_active, color: palette.warning),
                const SizedBox(width: AppSpacing.xs),
                Expanded(
                  child: Text(
                    s.programado ? 'Servicio programado' : 'Nuevo servicio',
                    style: textTheme.titleMedium,
                  ),
                ),
                Semantics(
                  label: 'Te quedan $_cuentaRegresiva para responder',
                  child: Text(
                    _cuentaRegresiva,
                    style: AppTextStyles.plate(
                      28,
                      color: urgente
                          ? Theme.of(context).colorScheme.error
                          : palette.warning,
                    ),
                  ),
                ),
              ],
            ),
            if (fecha != null) ...[
              const SizedBox(height: AppSpacing.xxs),
              Text(
                'Recojo ${_dia(fecha)} a las ${_hora.format(fecha)}',
                style: textTheme.bodyMedium,
              ),
            ],
            if (tipo != null && tipo.isNotEmpty) ...[
              const SizedBox(height: AppSpacing.xs),
              ServiceTypeBadge(tipo: tipo),
            ],
            const SizedBox(height: AppSpacing.sm),
            RouteStops(
              origen: s.origen?.direccion,
              destino: s.destino?.direccion,
            ),
            const SizedBox(height: AppSpacing.sm),
            if (pago != null)
              Text(
                'Recibes S/ ${pago.toStringAsFixed(2)}',
                style: textTheme.titleLarge,
              ),
            if (medio != null)
              Text(
                medioPagoLabel(medio),
                style: textTheme.bodySmall?.copyWith(
                  color: palette.textSecondary,
                ),
              ),
            if (s.pasajero != null)
              Text(
                'Pasajero: ${s.pasajero}',
                style: textTheme.bodySmall?.copyWith(
                  color: palette.textSecondary,
                ),
              ),
            if (observaciones != null && observaciones.isNotEmpty)
              Text(
                'Indicaciones: $observaciones',
                style: textTheme.bodySmall?.copyWith(
                  color: palette.textSecondary,
                ),
              ),
            const SizedBox(height: AppSpacing.md),
            Row(
              children: [
                Expanded(
                  child: AppButton.secondary(
                    label: 'Rechazar',
                    loading: _aceptando == false,
                    onPressed: _aceptando == null && _queda > Duration.zero
                        ? () => unawaited(_responder(aceptar: false))
                        : null,
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: AppButton.primary(
                    label: 'Aceptar',
                    loading: _aceptando ?? false,
                    onPressed: _aceptando == null && _queda > Duration.zero
                        ? () => unawaited(_responder(aceptar: true))
                        : null,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  /// "hoy" / "mañana" o la fecha.
  static String _dia(DateTime fecha) {
    final hoy = DateUtils.dateOnly(DateTime.now());
    final diff = DateUtils.dateOnly(fecha).difference(hoy).inDays;
    if (diff == 0) return 'hoy';
    if (diff == 1) return 'mañana';
    return _fecha.format(fecha);
  }
}
