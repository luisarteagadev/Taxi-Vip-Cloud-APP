import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:taxivip_driver/app.dart';
import 'package:taxivip_driver/core/config/env.dart';
import 'package:taxivip_driver/flavors.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  F.appFlavor = Flavor.values.firstWhere(
    (flavor) => flavor.name == appFlavor,
  );

  await Supabase.initialize(
    url: Env.supabaseUrl,
    publishableKey: Env.supabaseAnonKey,
  );
  await _iniciarFirebase();

  runApp(const ProviderScope(child: App()));
}

/// Firebase solo se usa para las notificaciones push de las ofertas. Sin su
/// configuración en env/<flavor>.json (o si falla) la app sigue sin ellas.
Future<void> _iniciarFirebase() async {
  final appId = defaultTargetPlatform == TargetPlatform.iOS
      ? Env.firebaseIosAppId
      : Env.firebaseAndroidAppId;
  if (Env.firebaseApiKey.isEmpty || appId.isEmpty) return;
  try {
    await Firebase.initializeApp(
      options: FirebaseOptions(
        apiKey: Env.firebaseApiKey,
        appId: appId,
        messagingSenderId: Env.firebaseMessagingSenderId,
        projectId: Env.firebaseProjectId,
      ),
    );
  } on Object catch (error) {
    debugPrint('Sin Firebase (no habrá notificaciones): $error');
  }
}
