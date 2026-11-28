import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:provider/provider.dart';

import 'config/theme.dart';
import 'controllers/auth_controller.dart';
import 'controllers/connection_controller.dart';
import 'services/api_client.dart';
import 'services/auth_service.dart';
import 'services/health_service.dart';
import 'services/token_storage.dart';
import 'views/auth/auth_gate.dart';

void main() => runApp(const TrailMateApp());

class TrailMateApp extends StatelessWidget {
  /// [apiClient] e [tokenStorage] só são passados nos testes (injeção de dependências).
  const TrailMateApp({super.key, this.apiClient, this.tokenStorage});

  final ApiClient? apiClient;
  final TokenStorage? tokenStorage;

  @override
  Widget build(BuildContext context) {
    // Provider liga as camadas: ApiClient/TokenStorage -> services -> controllers -> views.
    return MultiProvider(
      providers: [
        Provider<ApiClient>(create: (_) => apiClient ?? ApiClient(), dispose: (_, api) => api.dispose()),
        Provider<TokenStorage>(create: (_) => tokenStorage ?? SecureTokenStorage()),
        Provider<AuthService>(create: (ctx) => AuthService(ctx.read<ApiClient>(), ctx.read<TokenStorage>())),
        ChangeNotifierProvider<AuthController>(
          create: (ctx) => AuthController(ctx.read<AuthService>())..restoreSession(),
        ),
        // Etapa 1 (mantida): diagnóstico da ligação, acessível a partir do login.
        Provider<HealthService>(create: (ctx) => HealthService(ctx.read<ApiClient>())),
        ChangeNotifierProvider<ConnectionController>(
          create: (ctx) => ConnectionController(
            ctx.read<HealthService>(),
            baseUrl: ctx.read<ApiClient>().baseUrl,
          )..check(),
        ),
      ],
      child: MaterialApp(
        title: 'TrailMate',
        debugShowCheckedModeBanner: false,
        theme: AppTheme.light(),
        locale: const Locale('pt', 'PT'),
        supportedLocales: const [Locale('pt', 'PT')],
        localizationsDelegates: const [
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
        home: const AuthGate(),
      ),
    );
  }
}
