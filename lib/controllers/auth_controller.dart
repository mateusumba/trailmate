import 'package:flutter/foundation.dart';

import '../models/user.dart';
import '../services/api_client.dart';
import '../services/auth_service.dart';

/// Estado global da sessão.
enum AuthStatus {
  initializing, // a verificar o token guardado
  authenticated, // sessão válida
  unauthenticated, // sem sessão -> ecrã de login
  unavailable, // não foi possível verificar a sessão (API em baixo) – token mantido
}

/// CONTROLLER (MVC): guarda o estado da autenticação e coordena as ações do
/// utilizador (login, registo, logout, recuperar sessão). As Views só leem
/// este estado e chamam estes métodos; o HTTP fica no AuthService/ApiClient.
class AuthController extends ChangeNotifier {
  AuthController(this._service) {
    _service.onSessionExpired = _onSessionExpired;
  }

  final AuthService _service;

  AuthStatus _status = AuthStatus.initializing;
  User? _user;
  bool _busy = false;
  String? _error; // erro geral (banner)
  String? _notice; // aviso informativo (ex.: sessão expirada)
  Map<String, String> _fieldErrors = {};
  bool _disposed = false;

  AuthStatus get status => _status;
  User? get user => _user;
  bool get busy => _busy;
  String? get error => _error;
  String? get notice => _notice;

  /// Erro do servidor associado a um campo (ex.: 'email' já registado).
  String? fieldError(String campo) => _fieldErrors[campo];

  static const _mensagemSessaoExpirada = 'A tua sessão expirou. Inicia sessão novamente.';

  /// Chamado no arranque da app.
  Future<void> restoreSession() async {
    _status = AuthStatus.initializing;
    _error = null;
    _notify();
    try {
      final user = await _service.restoreSession();
      _user = user;
      _status = user == null ? AuthStatus.unauthenticated : AuthStatus.authenticated;
    } on ApiException catch (e) {
      _user = null;
      if (e.type == ApiErrorType.unauthorized) {
        _status = AuthStatus.unauthenticated;
        _notice = _mensagemSessaoExpirada;
      } else {
        _status = AuthStatus.unavailable;
        _error = e.message;
      }
    }
    _notify();
  }

  Future<bool> login(String email, String password) =>
      _autenticar(() => _service.login(email: email, password: password));

  Future<bool> register({
    required String nome,
    required String email,
    required String password,
    required String confirmarPassword,
  }) =>
      _autenticar(() => _service.register(
            nome: nome,
            email: email,
            password: password,
            confirmarPassword: confirmarPassword,
          ));

  Future<bool> _autenticar(Future<User> Function() operacao) async {
    if (_busy) return false;
    _busy = true;
    _error = null;
    _notice = null;
    _fieldErrors = {};
    _notify();
    try {
      _user = await operacao();
      _status = AuthStatus.authenticated;
      _busy = false;
      _notify();
      return true;
    } on ApiException catch (e) {
      _busy = false;
      if (e.type == ApiErrorType.conflict) {
        _fieldErrors = {'email': e.message}; // email já registado -> mostrar no campo
      } else {
        _error = e.message;
        _fieldErrors = {for (final f in e.fieldErrors) f.field: f.message};
      }
      _notify();
      return false;
    }
  }

  Future<void> logout() async {
    await _service.logout();
    _user = null;
    _error = null;
    _notice = null;
    _fieldErrors = {};
    _status = AuthStatus.unauthenticated;
    _notify();
  }

  /// Limpa erros/avisos quando o utilizador volta a escrever.
  void clearMessages() {
    if (_error == null && _notice == null && _fieldErrors.isEmpty) return;
    _error = null;
    _notice = null;
    _fieldErrors = {};
    _notify();
  }

  // Um pedido autenticado recebeu 401: o token já foi apagado pelo AuthService.
  void _onSessionExpired() {
    if (_status == AuthStatus.unauthenticated) return;
    _user = null;
    _status = AuthStatus.unauthenticated;
    _notice = _mensagemSessaoExpirada;
    _notify();
  }
    /// Chamado depois de editar o perfil: o nome/email novos aparecem logo em toda a app.
  void updateUser(User user) {
    _user = user;
    _notify();
  }

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
