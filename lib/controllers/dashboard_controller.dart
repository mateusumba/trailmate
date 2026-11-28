import 'package:flutter/foundation.dart';

import '../models/dashboard.dart';
import '../services/api_client.dart';
import '../services/dashboard_service.dart';

enum DashboardStatus { loading, loaded, error }

/// CONTROLLER: estado do ecrã inicial.
///  - primeira carga: [status] = loading -> loaded | error
///  - atualizar (puxar para baixo / botão): mantém os dados antigos no ecrã;
///    se falhar, [error] fica preenchido e a View mostra um aviso por cima dos dados.
/// Um 401 NÃO é tratado aqui: o ApiClient avisa o AuthController, que termina a sessão.
class DashboardController extends ChangeNotifier {
  DashboardController(this._service);

  final DashboardService _service;

  DashboardStatus _status = DashboardStatus.loading;
  DashboardData? _data;
  String? _error;
  Future<void>? _emCurso;
  bool _disposed = false;

  DashboardStatus get status => _status;
  DashboardData? get data => _data;
  String? get error => _error;
  bool get isLoading => _emCurso != null;

  /// Carrega (ou recarrega) os dados. Pedidos repetidos enquanto um está em curso reutilizam-no.
  Future<void> load() => _emCurso ??= _carregar();

  Future<void> _carregar() async {
    if (_data == null) _status = DashboardStatus.loading;
    _error = null;
    _notify();
    try {
      _data = await _service.fetch();
      _status = DashboardStatus.loaded;
    } on ApiException catch (e) {
      _error = e.message;
      _status = _data == null ? DashboardStatus.error : DashboardStatus.loaded;
    } finally {
      _emCurso = null;
    }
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
