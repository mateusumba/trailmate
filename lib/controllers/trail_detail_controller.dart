import 'package:flutter/foundation.dart';

import '../models/trail.dart';
import '../services/api_client.dart';
import '../services/trail_service.dart';

/// CONTROLLER: ecrã de detalhe. Mostra logo o percurso recebido da lista e, em segundo plano,
/// pede-o outra vez ao servidor (GET /routes/:id) para ter os dados mais recentes.
class TrailDetailController extends ChangeNotifier {
  TrailDetailController(this._service, Trail inicial) : _trail = inicial;

  final TrailService _service;

  Trail _trail;
  String? _error;
  bool _aAtualizar = false;
  bool _disposed = false;

  Trail get trail => _trail;
  String? get error => _error;
  bool get isRefreshing => _aAtualizar;

  Future<void> refresh() async {
    _aAtualizar = true;
    _error = null;
    _notify();
    try {
      _trail = await _service.get(_trail.id);
    } on ApiException catch (e) {
      _error = e.type == ApiErrorType.notFound ? 'Este percurso já não está disponível.' : e.message;
    }
    _aAtualizar = false;
    _notify();
  }
    /// Chamado depois de editar (o formulário devolve o percurso atualizado).
  void replace(Trail atualizado) {
    _trail = atualizado;
    _error = null;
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
