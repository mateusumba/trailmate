import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:provider/provider.dart';

import 'config/theme.dart';
import 'controllers/connection_controller.dart';
import 'services/api_client.dart';
import 'services/health_service.dart';
import 'views/startup/connection_view.dart';

void main() => runApp(const TrailMateApp());

class TrailMateApp extends StatelessWidget {
  const TrailMateApp({super.key});

  @override
  Widget build(BuildContext context) {
    // Provider liga as camadas: um único ApiClient -> services -> controllers -> views.
    return MultiProvider(
      providers: [
        Provider<ApiClient>(create: (_) => ApiClient(), dispose: (_, api) => api.dispose()),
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
        home: const ConnectionView(),
      ),
    );
  }
}
