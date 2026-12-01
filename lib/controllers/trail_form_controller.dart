import 'package:flutter/foundation.dart';

import '../models/trail.dart';
import '../models/trail_input.dart';
import '../services/api_client.dart';
import 'trails_controller.dart';

/// CONTROLLER: formulário de criar/editar percurso. Envia os dados (via TrailsController)
/// e guarda o erro geral e os erros por campo devolvidos pelo servidor para a View mostrar.
class TrailFormController extends ChangeNotifier {
  TrailFormController(this._trails, {this.editing});

  final TrailsController _trails;
  final Trail? editing;

  bool _aGuardar = false;
  String? _error;
  ApiException? _excecao;
  bool _disposed = false;

  bool get saving => _aGuardar;
  String? get error => _error;

  /// Erro do servidor associado a um campo (ex.: "nome", "distancia_km").
  String? fieldError(String campo) => _excecao?.messageFor(campo);

  Future<TrailResult> submit(TrailInput input) async {
    if (_aGuardar) {
      return const TrailResult.failed(ApiException(ApiErrorType.unknown, 'Já está a guardar. Aguarda um momento.'));
    }
    _aGuardar = true;
    _error = null;
    _excecao = null;
    _notify();

    final r = editing == null ? await _trails.create(input) : await _trails.update(editing!.id, input);

    _aGuardar = false;
    if (!r.ok) {
      _excecao = r.exception;
      _error = r.error;
    }
    _notify();
    return r;
  }

  void clearError() {
    if (_error == null && _excecao == null) return;
    _error = null;
    _excecao = null;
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