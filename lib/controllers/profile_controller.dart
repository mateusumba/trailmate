import 'package:flutter/foundation.dart';

import '../services/api_client.dart';
import '../services/auth_service.dart';
import 'auth_controller.dart';

/// CONTROLLER: ecrã "Editar perfil". Guarda o estado de duas operações independentes
/// (dados pessoais e palavra-passe) e os erros que o servidor devolver, por campo.
class ProfileController extends ChangeNotifier {
  ProfileController(this._service, this._auth);

  final AuthService _service;
  final AuthController _auth;

  bool _guardarPerfil = false;
  String? _erroPerfil;
  ApiException? _excPerfil;

  bool _guardarPassword = false;
  String? _erroPassword;
  ApiException? _excPassword;

  bool _disposed = false;

  bool get savingProfile => _guardarPerfil;
  String? get profileError => _erroPerfil;
  bool get savingPassword => _guardarPassword;
  String? get passwordError => _erroPassword;

  String? profileFieldError(String campo) {
    final e = _excPerfil;
    if (e == null) return null;
    // Email já usado por outra conta (409): mostra a mensagem junto ao campo do email.
    if (campo == 'email' && e.type == ApiErrorType.conflict) return e.message;
    return e.messageFor(campo);
  }

  String? passwordFieldError(String campo) => _excPassword?.messageFor(campo);

  Future<bool> saveProfile({required String nome, required String email}) async {
    if (_guardarPerfil) return false;
    _guardarPerfil = true;
    _erroPerfil = null;
    _excPerfil = null;
    _notify();
    try {
      final user = await _service.updateProfile(nome: nome, email: email);
      _auth.updateUser(user);
      _guardarPerfil = false;
      _notify();
      return true;
    } on ApiException catch (e) {
      _guardarPerfil = false;
      _excPerfil = e;
      _erroPerfil = e.type == ApiErrorType.conflict ? null : e.message;
      _notify();
      return false;
    }
  }

  Future<bool> changePassword({required String atual, required String nova}) async {
    if (_guardarPassword) return false;
    _guardarPassword = true;
    _erroPassword = null;
    _excPassword = null;
    _notify();
    try {
      await _service.changePassword(atual: atual, nova: nova);
      _guardarPassword = false;
      _notify();
      return true;
    } on ApiException catch (e) {
      _guardarPassword = false;
      _excPassword = e;
      _erroPassword = e.message;
      _notify();
      return false;
    }
  }

  void clearProfileError() {
    if (_erroPerfil == null && _excPerfil == null) return;
    _erroPerfil = null;
    _excPerfil = null;
    _notify();
  }

  void clearPasswordError() {
    if (_erroPassword == null && _excPassword == null) return;
    _erroPassword = null;
    _excPassword = null;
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