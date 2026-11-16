import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:taxivip_driver/core/theme/app_spacing.dart';
import 'package:taxivip_driver/presentation/widgets/ui/brand_mark.dart';
import 'package:taxivip_driver/providers/auth_providers.dart';
import 'package:taxivip_driver/services/supabase_client.dart';

class SplashScreen extends ConsumerStatefulWidget {
  const SplashScreen({super.key});

  @override
  ConsumerState<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends ConsumerState<SplashScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _redirect());
  }

  Future<void> _redirect() async {
    final client = ref.read(supabaseClientProvider);
    var authorized = false;

    // Una sesión restaurada también debe pertenecer a un conductor.
    if (client.auth.currentSession != null) {
      try {
        await checkMustChangePassword(
          client,
          ref.read(mustChangePasswordProvider),
        );
        await verifyConductorAccess(client, ref.read(accessGrantedProvider));
        authorized = true;
      } on Object {
        // Sin rol de conductor (ya se cerró la sesión) o sin conexión:
        // se pide login de nuevo.
      }
    }

    if (!mounted) return;
    context.go(authorized ? '/home' : '/login');
  }

  @override
  Widget build(BuildContext context) {
    return const Scaffold(
      body: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            BrandMark(),
            SizedBox(height: AppSpacing.xl),
            SizedBox(width: 120, child: LinearProgressIndicator()),
          ],
        ),
      ),
    );
  }
}
