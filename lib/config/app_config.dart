import 'package:flutter/foundation.dart';

/// Configuração global da aplicação.
///
/// A URL da API escolhe-se automaticamente:
///  - Emulador Android  -> http://10.0.2.2:3000/api  (10.0.2.2 = o PC visto do emulador)
///  - Windows/outros    -> http://localhost:3000/api
///  - Telemóvel físico  -> passar o IP do PC ao executar:
///      flutter run --dart-define=API_BASE_URL=http://192.168.1.50:3000/api
class AppConfig {
  AppConfig._();

  static const String _override = String.fromEnvironment('API_BASE_URL');

  static String get apiBaseUrl {
    if (_override.isNotEmpty) return _override;
    if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android) {
      return 'http://10.0.2.2:3000/api';
    }
    return 'http://localhost:3000/api';
  }

  /// Tempo máximo à espera de uma resposta da API.
  static const Duration requestTimeout = Duration(seconds: 15);
}
