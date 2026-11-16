import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:taxivip_driver/data/models/horario.dart';
import 'package:taxivip_driver/services/backend_api.dart';

/// Horario del día del conductor (`GET /conductor/horario`). Se refresca al
/// deslizar en el Inicio, al elegir o pedir un cambio y cuando llega la
/// notificación de que la central respondió.
final FutureProvider<HorarioHoy> horarioHoyProvider =
    FutureProvider.autoDispose<HorarioHoy>((ref) async {
      final data = await ref.watch(backendApiProvider).horario();
      return HorarioHoy.fromMap(data);
    });
