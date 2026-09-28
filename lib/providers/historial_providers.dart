import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart';
import 'package:intl/intl.dart';
import 'package:taxivip_driver/data/models/servicio.dart';
import 'package:taxivip_driver/services/backend_api.dart';

/// Periodo del historial, contado hacia atrás desde hoy (hoy incluido).
enum RangoHistorial {
  hoy('Hoy', 1),
  semana('7 días', 7),
  mes('30 días', 30);

  const RangoHistorial(this.label, this.dias);

  final String label;
  final int dias;
}

/// Estado de los servicios del historial.
enum EstadoHistorial {
  todos('Todos'),
  finalizado('Finalizados'),
  cancelado('Cancelados');

  const EstadoHistorial(this.label);

  final String label;
}

typedef FiltroHistorial = ({RangoHistorial rango, EstadoHistorial estado});

/// Filtros elegidos en la pantalla de Historial.
class HistorialFiltro extends Notifier<FiltroHistorial> {
  @override
  FiltroHistorial build() =>
      (rango: RangoHistorial.semana, estado: EstadoHistorial.todos);

  void setRango(RangoHistorial rango) =>
      state = (rango: rango, estado: state.estado);

  void setEstado(EstadoHistorial estado) =>
      state = (rango: state.rango, estado: estado);
}

final NotifierProvider<HistorialFiltro, FiltroHistorial>
historialFiltroProvider =
    NotifierProvider.autoDispose<HistorialFiltro, FiltroHistorial>(
      HistorialFiltro.new,
    );

/// Lo cargado hasta ahora: las páginas ya pedidas, concatenadas.
typedef HistorialEstado = ({
  List<Servicio> items,
  int pagina,
  bool hayMas,
  bool cargandoMas,
});

/// Servicios pasados (finalizados y cancelados) del conductor, del más
/// reciente al más antiguo, por `GET /conductor/historial`. Al cambiar el
/// filtro vuelve a la página 1; [cargarMas] agrega la siguiente.
class Historial extends AsyncNotifier<HistorialEstado> {
  static final _dia = DateFormat('yyyy-MM-dd');

  @override
  Future<HistorialEstado> build() async {
    final filtro = ref.watch(historialFiltroProvider);
    final pagina = await _pedir(filtro, 1);
    return (
      items: pagina.items,
      pagina: 1,
      hayMas: pagina.hayMas,
      cargandoMas: false,
    );
  }

  /// Agrega la siguiente página. Si falla, deja lo ya cargado y relanza el
  /// error para que la pantalla lo muestre.
  Future<void> cargarMas() async {
    final actual = state.value;
    if (actual == null || !actual.hayMas || actual.cargandoMas) return;

    final filtro = ref.read(historialFiltroProvider);
    state = AsyncData((
      items: actual.items,
      pagina: actual.pagina,
      hayMas: actual.hayMas,
      cargandoMas: true,
    ));
    try {
      final siguiente = await _pedir(filtro, actual.pagina + 1);
      // Si el filtro cambió mientras tanto, build ya recargó: se descarta.
      if (!ref.mounted || ref.read(historialFiltroProvider) != filtro) return;
      state = AsyncData((
        items: [...actual.items, ...siguiente.items],
        pagina: actual.pagina + 1,
        hayMas: siguiente.hayMas,
        cargandoMas: false,
      ));
    } on Object {
      if (ref.mounted) state = AsyncData(actual);
      rethrow;
    }
  }

  Future<({List<Servicio> items, bool hayMas})> _pedir(
    FiltroHistorial filtro,
    int pagina,
  ) async {
    final hoy = DateUtils.dateOnly(DateTime.now());
    final desde = hoy.subtract(Duration(days: filtro.rango.dias - 1));
    final data = await ref
        .read(backendApiProvider)
        .historial(
          estado: filtro.estado.name,
          desde: _dia.format(desde),
          hasta: _dia.format(hoy),
          pagina: pagina,
        );
    return (
      items: [
        for (final item in data['items'] as List? ?? const [])
          if (item is Map<String, dynamic>) Servicio.fromMap(item),
      ],
      hayMas: data['hay_mas'] == true,
    );
  }
}

final AsyncNotifierProvider<Historial, HistorialEstado> historialProvider =
    AsyncNotifierProvider.autoDispose<Historial, HistorialEstado>(
      Historial.new,
    );

/// Detalle de un servicio del historial (`GET /conductor/historial/:id`),
/// con las horas de cada paso y el motivo si se canceló.
final FutureProviderFamily<ServicioDetalle, String> historialDetalleProvider =
    FutureProvider.autoDispose.family<ServicioDetalle, String>((
      ref,
      servicioId,
    ) async {
      final data = await ref
          .watch(backendApiProvider)
          .detalleHistorial(servicioId);
      return ServicioDetalle.fromMap(data);
    });
