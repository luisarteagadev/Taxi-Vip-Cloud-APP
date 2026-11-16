import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:taxivip_driver/data/models/conductor_perfil.dart';
import 'package:taxivip_driver/services/backend_api.dart';
import 'package:taxivip_driver/services/supabase_client.dart';

/// Resumen de hoy para el Inicio: servicios que finalizó y lo que recibió.
typedef ResumenHoy = ({int servicios, double ingresos});

/// `GET /conductor/resumen-hoy` (día en hora de Lima). Los ingresos incluyen
/// el cargo por anulación de un servicio cancelado hoy.
final FutureProvider<ResumenHoy> resumenHoyProvider =
    FutureProvider.autoDispose<ResumenHoy>((ref) async {
      final data = await ref.watch(backendApiProvider).resumenHoy();
      final ingresos = data['ingresos'];
      return (
        servicios: (data['servicios'] as num?)?.toInt() ?? 0,
        ingresos: ingresos is num
            ? ingresos.toDouble()
            : double.tryParse('$ingresos') ?? 0,
      );
    });

/// Ficha del conductor autenticado: `conductores` + sus datos personales
/// (`usuarios`), el horario de su turno y su vehículo, en un solo select.
/// Columnas explícitas: nunca `*` sobre `usuarios`.
///
/// Se conserva mientras dure la sesión (el menú lateral no la vuelve a pedir
/// cada vez que se abre) y se descarta cuando cambia el usuario: al cerrar
/// sesión o al entrar con otra cuenta. Perfil la refresca deslizando.
final FutureProvider<ConductorPerfil> currentConductorProvider =
    FutureProvider<ConductorPerfil>((ref) async {
      final client = ref.watch(supabaseClientProvider);
      final userId = client.auth.currentUser?.id;
      final subscription = client.auth.onAuthStateChange.listen((data) {
        if (data.session?.user.id != userId) ref.invalidateSelf();
      });
      ref.onDispose(() => unawaited(subscription.cancel()));
      if (userId == null) {
        throw StateError('No hay una sesión activa.');
      }

      final row = await client
          .from('conductores')
          .select(
            'id, habilitado, calificacion_promedio, hora_inicio, hora_fin, '
            'usuarios(nombres, apellidos, dni, telefono, correo, foto_url), '
            'turnos(nombre, hora_inicio, hora_fin), '
            'vehiculos(placa, marca, modelo, anio, color, tipo, '
            'aire_acondicionado)',
          )
          .eq('usuario_id', userId)
          .single();
      return ConductorPerfil.fromRow(row);
    });
