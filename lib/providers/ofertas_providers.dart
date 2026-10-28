import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:taxivip_driver/data/models/oferta.dart';
import 'package:taxivip_driver/services/backend_api.dart';

/// Cada cuánto se vuelven a pedir las ofertas mientras una pantalla las
/// muestra. La notificación push las trae al instante; esto cubre al
/// conductor sin notificaciones (sin Firebase o con el permiso negado).
const ofertasRefresco = Duration(seconds: 15);

/// Ofertas vigentes del conductor (como mucho una). Se leen del backend y no
/// de Supabase porque llevan lo que recibe el conductor, que la RLS no le
/// deja leer directo.
final FutureProvider<List<Oferta>> misOfertasProvider =
    FutureProvider.autoDispose<List<Oferta>>((ref) async {
      final timer = Timer(ofertasRefresco, ref.invalidateSelf);
      ref.onDispose(timer.cancel);

      final data = await ref.watch(backendApiProvider).ofertas();
      return [
        for (final item in data)
          if (item is Map<String, dynamic>) Oferta.fromMap(item),
      ];
    });
