import 'package:flutter/foundation.dart';

import '../models/adventure.dart';
import '../models/adventure_input.dart';
import '../models/trail.dart';
import '../services/api_client.dart';
import '../services/trail_service.dart';
import 'adventures_controller.dart';
import 'load_status.dart';

/// CONTROLLER: formulário de criar/editar aventura. Carrega os percursos para o seletor
/// (GET /routes), envia os dados e guarda os erros do servidor (por campo) para a View mostrar.
class AdventureFormController extends ChangeNotifier {
  AdventureFormController(this._trails, this._adventures, {this.editing});

  final TrailService _trails;
  final AdventuresController _adventures;
  final Adventure? editing;

  LoadStatus _trailsStatus = LoadStatus.loading;
  List<Trail> _trailList = const [];
  String? _trailsError;
  bool _aGuardar = false;
  String? _error;
  ApiException? _excecao;
  bool _disposed = false;

  LoadStatus get trailsStatus => _trailsStatus;
  List<Trail> get trails => _trailList;
  String? get trailsError => _trailsError;
  bool get saving => _aGuardar;
  String? get error => _error;

  /// Erro do servidor associado a um campo (ex.: "data_hora", "participantes[0].nome").
  String? fieldError(String campo) => _excecao?.messageFor(campo);

  Future<void> loadTrails() async {
    _trailsStatus = LoadStatus.loading;
    _trailsError = null;
    _notify();
    try {
      _trailList = await _trails.list();
      _trailsStatus = LoadStatus.loaded;
    } on ApiException catch (e) {
      _trailsError = e.message;
      _trailsStatus = LoadStatus.error;
    }
    _notify();
  }

  Future<AdventureResult> submit(AdventureInput input) async {
    if (_aGuardar) {
      return const AdventureResult.failed(ApiException(ApiErrorType.unknown, 'Já está a guardar. Aguarda um momento.'));
    }
    _aGuardar = true;
    _error = null;
    _excecao = null;
    _notify();

    final r = editing == null
        ? await _adventures.create(input)
        : await _adventures.update(editing!.id, input);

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
