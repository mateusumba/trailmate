import 'dart:async';

import '../models/user.dart';
import 'api_client.dart';
import 'token_storage.dart';

/// SERVICE (MVC): tudo o que é autenticação com a API + persistência do token.
/// Endpoints usados: POST /auth/register, POST /auth/login, GET /users/me.
class AuthService {
  AuthService(this._api, this._storage);

  final ApiClient _api;
  final TokenStorage _storage;

  /// Registada pelo controller: corre quando um pedido autenticado recebe 401.
  /// Antes de avisar, limpa o token (memória + armazenamento).
  set onSessionExpired(void Function()? callback) {
    _api.onUnauthorized = callback == null
        ? null
        : () {
            unawaited(_storage.delete());
            _api.setToken(null);
            callback();
          };
  }

  Future<User> register({
    required String nome,
    required String email,
    required String password,
    required String confirmarPassword,
  }) async {
    final json = await _api.post('/auth/register', body: {
      'nome': nome,
      'email': email,
      'password': password,
      'confirmar_password': confirmarPassword,
    });
    return _iniciarSessao(json);
  }

  Future<User> login({required String email, required String password}) async {
    final json = await _api.post('/auth/login', body: {'email': email, 'password': password});
    return _iniciarSessao(json);
  }
  /// PUT /users/me -> devolve o utilizador atualizado. Email repetido dá 409.
  Future<User> updateProfile({required String nome, required String email}) async =>
      _lerUser(await _api.put('/users/me', body: {'nome': nome, 'email': email}));

  /// PUT /users/me/password. Se a palavra-passe atual estiver errada, o servidor
  /// devolve 400 com o erro no campo "password_atual".
  Future<void> changePassword({required String atual, required String nova}) async {
    await _api.put('/users/me/password', body: {'password_atual': atual, 'password_nova': nova});
  }
  /// Ao abrir a app: se há token guardado, confirma-o na API (GET /users/me).
  /// Devolve null se não há token. Se a API disser 401, o token é apagado.
  /// Se falhar por rede/servidor, o token MANTÉM-SE (não se faz logout por a API estar em baixo).
  Future<User?> restoreSession() async {
    final token = await _storage.read();
    if (token == null || token.isEmpty) return null;
    _api.setToken(token);
    try {
      return _lerUser(await _api.get('/users/me'));
    } on ApiException catch (e) {
      if (e.type == ApiErrorType.unauthorized) await _limpar();
      rethrow;
    }
  }

  Future<void> logout() => _limpar();

  Future<void> _limpar() async {
    _api.setToken(null);
    await _storage.delete();
  }

  Future<User> _iniciarSessao(dynamic json) async {
    final token = json is Map ? json['token'] : null;
    if (token is! String || token.isEmpty) throw _respostaInvalida();
    final user = _lerUser(json['user']);
    await _storage.write(token);
    _api.setToken(token);
    return user;
  }

  User _lerUser(dynamic json) {
    try {
      return User.fromJson(json as Map<String, dynamic>);
    } catch (_) {
      throw _respostaInvalida();
    }
  }

  ApiException _respostaInvalida() =>
      const ApiException(ApiErrorType.invalidResponse, 'Resposta inválida do servidor.');
}
