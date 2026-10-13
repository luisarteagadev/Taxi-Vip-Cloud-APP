import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:taxivip_driver/core/theme/app_spacing.dart';
import 'package:taxivip_driver/presentation/widgets/app_drawer.dart';
import 'package:taxivip_driver/presentation/widgets/panic_button.dart';

/// Esqueleto de las secciones del menú lateral (Inicio, Servicios,
/// Historial, Perfil): AppBar con [title], el botón de pánico y el menú.
///
/// Estas secciones se abren con `go` (reemplazan la pantalla), así que el
/// botón atrás de Android vuelve a Inicio en lugar de cerrar la app. En
/// Inicio ([isHome]) el botón atrás se comporta normal.
class DrawerPage extends StatelessWidget {
  const DrawerPage({
    required this.title,
    required this.body,
    this.isHome = false,
    super.key,
  });

  final String title;
  final Widget body;
  final bool isHome;

  @override
  Widget build(BuildContext context) {
    final scaffold = Scaffold(
      appBar: AppBar(
        title: Text(title),
        // El margen alinea SOS con el borde de la página (16 dp).
        actions: const [
          PanicButton(),
          SizedBox(width: AppSpacing.xs),
        ],
      ),
      drawer: const AppDrawer(),
      body: body,
    );
    if (isHome) return scaffold;

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) context.go('/home');
      },
      child: scaffold,
    );
  }
}
