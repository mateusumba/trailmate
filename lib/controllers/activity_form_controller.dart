import 'package:flutter/foundation.dart';

import '../models/activity_input.dart';
import '../models/trail.dart';
import '../services/api_client.dart';
import '../services/trail_service.dart';
import 'activities_controller.dart';
import 'load_status.dart';

/// CONTROLLER: formulário de registo de atividade. Carrega os percursos para o seletor
/// (GET /routes), envia os dados e guarda os erros do servidor (por campo) para a View mostrar.
class ActivityFormController extends ChangeNotifier {
  ActivityFormController(this._trails, this._activities);

  final TrailService _trails;
  final ActivitiesController _activities;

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

  /// Erro do servidor associado a um campo (ex.: "data", "distancia_km").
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

  Future<ActivityResult> submit(ActivityInput input) async {
    if (_aGuardar) {
      return const ActivityResult.failed(ApiException(ApiErrorType.unknown, 'Já está a guardar. Aguarda um momento.'));
    }
    _aGuardar = true;
    _error = null;
    _excecao = null;
    _notify();

    final r = await _activities.create(input);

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