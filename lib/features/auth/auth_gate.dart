import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/widgets/polka_dot_background.dart';
import '../catalog/catalog_screen.dart';
import 'auth_provider.dart';
import 'login_screen.dart';

class AuthGate extends StatelessWidget {
  const AuthGate({super.key});

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();

    if (auth.isInitializing) {
      return const Scaffold(
        body: PolkaDotBackground(
          child: Center(child: CircularProgressIndicator()),
        ),
      );
    }

    if (auth.isAuthenticated) {
      return const CatalogScreen();
    }

    return const LoginScreen();
  }
}
