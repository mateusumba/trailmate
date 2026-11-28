import 'package:flutter/foundation.dart';

import '../services/api_client.dart';
import '../services/health_service.dart';

enum ConnectionStatus { checking, online, offline }

/// CONTROLLER (MVC): guarda o estado da verificação e fala com o service.
/// A View só observa este objeto e chama check() quando o utilizador carrega em "Tentar de novo".
class ConnectionController extends ChangeNotifier {
  ConnectionController(this._service, {required this.baseUrl});

  final HealthService _service;
  final String baseUrl;

  ConnectionStatus _status = ConnectionStatus.checking;
  String? _error;
  bool _disposed = false;

  ConnectionStatus get status => _status;
  String? get error => _error;

  Future<void> check() async {
    _status = ConnectionStatus.checking;
    _error = null;
    notifyListeners();

    try {
      final ok = await _service.isOnline();
      _status = ok ? ConnectionStatus.online : ConnectionStatus.offline;
      if (!ok) _error = 'O servidor respondeu, mas não com o formato esperado.';
    } on ApiException catch (e) {
      _status = ConnectionStatus.offline;
      _error = e.message;
    }
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
