import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// Onde o token JWT fica guardado entre execuções da app.
abstract class TokenStorage {
  Future<String?> read();
  Future<void> write(String token);
  Future<void> delete();
}

/// Armazenamento seguro:
///  - Android: Keystore (cifrado); Web (Chrome/Edge): armazenamento do browser cifrado
///    com WebCrypto (menos seguro que o telemóvel, aceitável para este projeto).
/// Falhas de leitura/escrita são tratadas como "sem token": a app nunca rebenta
/// por causa do armazenamento, apenas pede novo login.
class SecureTokenStorage implements TokenStorage {
  SecureTokenStorage([FlutterSecureStorage? storage]) : _storage = storage ?? const FlutterSecureStorage();

  static const _key = 'trailmate_auth_token';
  final FlutterSecureStorage _storage;

  @override
  Future<String?> read() async {
    try {
      return await _storage.read(key: _key);
    } catch (_) {
      return null;
    }
  }

  @override
  Future<void> write(String token) async {
    try {
      await _storage.write(key: _key, value: token);
    } catch (_) {
      // Sem persistência: a sessão funciona até fechar a app.
    }
  }

  @override
  Future<void> delete() async {
    try {
      await _storage.delete(key: _key);
    } catch (_) {}
  }
}

/// Implementação em memória, usada nos testes.
class MemoryTokenStorage implements TokenStorage {
  MemoryTokenStorage([this.token]);
  String? token;

  @override
  Future<String?> read() async => token;

  @override
  Future<void> write(String value) async => token = value;

  @override
  Future<void> delete() async => token = null;
}
