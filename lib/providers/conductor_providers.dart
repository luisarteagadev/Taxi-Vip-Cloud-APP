import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:taxivip_driver/services/supabase_client.dart';

/// Datos del conductor autenticado, leídos desde `public.conductores`.
final FutureProvider<Map<String, dynamic>> currentConductorProvider =
    FutureProvider.autoDispose<Map<String, dynamic>>((ref) async {
      final client = ref.watch(supabaseClientProvider);
      final userId = client.auth.currentUser?.id;
      if (userId == null) {
        throw StateError('No hay una sesión activa.');
      }

      return client
          .from('conductores')
          .select()
          .eq('usuario_id', userId)
          .single();
    });
