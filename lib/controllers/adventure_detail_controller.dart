import 'package:flutter/foundation.dart';

import '../models/adventure.dart';
import '../models/enums.dart';
import '../services/adventure_service.dart';
import '../services/api_client.dart';
import 'adventures_controller.dart';

/// CONTROLLER: ecrã de detalhe de uma aventura. Mostra logo o que recebeu e atualiza em segundo plano
/// (GET /adventures/:id). As alterações passam pelo AdventuresController para a agenda e o Início ficarem iguais.
class AdventureDetailController extends ChangeNotifier {
  AdventureDetailController(this._service, this._adventures, Adventure inicial) : _adventure = inicial;

  final AdventureService _service;
  final AdventuresController _adventures;

  Adventure _adventure;
  String? _error;
  bool _ocupado = false;
  bool _disposed = false;

  Adventure get adventure => _adventure;
  String? get error => _error;
  bool get busy => _ocupado;

  Future<void> refresh() async {
    _error = null;
    try {
      _adventure = await _service.get(_adventure.id);
    } on ApiException catch (e) {
      _error = e.type == ApiErrorType.notFound ? 'Esta aventura já não existe.' : e.message;
    }
    _notify();
  }

  /// Chamado depois de editar (o formulário devolve a aventura atualizada).
  void replace(Adventure atualizada) {
    _adventure = atualizada;
    _error = null;
    _notify();
  }

  Future<AdventureResult> setStatus(AdventureStatus estado) async {
    _ocupado = true;
    _notify();
    final r = await _adventures.setStatus(_adventure.id, estado);
    if (r.adventure != null) _adventure = r.adventure!;
    _ocupado = false;
    _notify();
    return r;
  }

  Future<AdventureResult> remove() async {
    _ocupado = true;
    _notify();
    final r = await _adventures.remove(_adventure.id);
    _ocupado = false;
    _notify();
    return r;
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
