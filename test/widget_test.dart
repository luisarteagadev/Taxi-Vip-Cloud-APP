import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

import 'package:taxivip_driver/app.dart';
import 'package:taxivip_driver/flavors.dart';
import 'package:taxivip_driver/router.dart';

void main() {
  testWidgets('App renders the current route without crashing', (
    tester,
  ) async {
    F.appFlavor = Flavor.dev;

    final testRouter = GoRouter(
      initialLocation: '/test',
      routes: [
        GoRoute(
          path: '/test',
          builder: (context, state) => const Scaffold(
            body: Center(child: Text('smoke-test-ok')),
          ),
        ),
      ],
    );

    await tester.pumpWidget(
      ProviderScope(
        overrides: [routerProvider.overrideWithValue(testRouter)],
        child: const App(),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('smoke-test-ok'), findsOneWidget);
  });
}
