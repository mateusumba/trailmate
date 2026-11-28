import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../config/theme.dart';
import '../../controllers/auth_controller.dart';
import '../../widgets/brand_logo.dart';
import '../../widgets/state_views.dart';
import '../home/home_view.dart';
import 'login_view.dart';

/// Guarda da navegação: decide o que mostrar consoante o estado da sessão.
///  - a verificar  -> splash
///  - sem sessão   -> login (nunca se vê a área autenticada)
///  - com sessão   -> área principal
/// Quando a sessão termina (logout ou expirada), fecha todos os ecrãs empilhados
/// para o utilizador não ficar numa página autenticada.
class AuthGate extends StatefulWidget {
  const AuthGate({super.key});

  @override
  State<AuthGate> createState() => _AuthGateState();
}

class _AuthGateState extends State<AuthGate> {
  late final AuthController _auth;
  late AuthStatus _anterior;

  @override
  void initState() {
    super.initState();
    _auth = context.read<AuthController>();
    _anterior = _auth.status;
    _auth.addListener(_onAuthChanged);
  }

  void _onAuthChanged() {
    final agora = _auth.status;
    if (_anterior == AuthStatus.authenticated && agora != AuthStatus.authenticated && mounted) {
      Navigator.of(context).popUntil((route) => route.isFirst);
    }
    _anterior = agora;
  }

  @override
  void dispose() {
    _auth.removeListener(_onAuthChanged);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthController>();
    return switch (auth.status) {
      AuthStatus.initializing => const SplashView(),
      AuthStatus.authenticated => const HomeView(),
      AuthStatus.unauthenticated => const LoginView(),
      AuthStatus.unavailable => Scaffold(
          body: SafeArea(
            child: Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const BrandLogo(size: 72),
                  const SizedBox(height: AppSpacing.md),
                  ErrorView(
                    message: auth.error ?? 'Não foi possível verificar a sessão.',
                    onRetry: auth.restoreSession,
                  ),
                  TextButton(onPressed: auth.logout, child: const Text('Usar outra conta')),
                ],
              ),
            ),
          ),
        ),
    };
  }
}
