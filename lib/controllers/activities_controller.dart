import 'dart:async';

import 'package:flutter/foundation.dart';

import '../models/activity.dart';
import '../models/activity_input.dart';
import '../models/enums.dart';
import '../services/activity_service.dart';
import '../services/api_client.dart';
import 'load_status.dart';

/// Resultado de uma operação de escrita (registar, eliminar).
class ActivityResult {
  const ActivityResult.ok([this.activity]) : exception = null;
  const ActivityResult.failed(ApiException this.exception) : activity = null;

  final Activity? activity;
  final ApiException? exception;

  bool get ok => exception == null;
  String? get error => exception?.message;
}

/// CONTROLLER: histórico e estatísticas (estado partilhado pelo Histórico e pelo formulário).
/// Carrega a lista (com filtro por tipo, feito no servidor) e as estatísticas.
/// [onChanged] avisa a HomeView para atualizar a Agenda e o Início quando algo muda.
class ActivitiesController extends ChangeNotifier {
  ActivitiesController(this._service, {this.onChanged});

  final ActivityService _service;
  final VoidCallback? onChanged;

  LoadStatus _status = LoadStatus.loading;
  List<Activity> _activities = const [];
  ActivityStats _stats = ActivityStats.empty;
  String? _error;
  TrailType? _tipo;
  bool _carregada = false;
  bool _aCarregar = false;
  int _pedido = 0; // identifica o pedido mais recente (ignora respostas atrasadas)
  bool _disposed = false;

  LoadStatus get status => _status;
  List<Activity> get activities => _activities;
  ActivityStats get stats => _stats;
  String? get error => _error;
  TrailType? get tipo => _tipo;
  bool get isRefreshing => _aCarregar;

  Future<void> load() async {
    final meu = ++_pedido;
    _aCarregar = true;
    _error = null;
    if (!_carregada || _status == LoadStatus.error) _status = LoadStatus.loading;
    _notify();

    List<Activity>? lista;
    ActivityStats? estatisticas;
    String? erro;
    try {
      lista = await _service.list(tipo: _tipo);
      estatisticas = await _service.stats();
    } on ApiException catch (e) {
      erro = e.message;
    }
    if (meu != _pedido) return; // chegou um pedido mais recente

    _aCarregar = false;
    if (lista != null && estatisticas != null) {
      _activities = lista;
      _stats = estatisticas;
      _status = LoadStatus.loaded;
      _carregada = true;
    } else {
      _error = erro;
      _status = LoadStatus.error;
    }
    _notify();
  }

  /// Carregar no filtro já ativo desativa-o.
  Future<void> toggleTipo(TrailType tipo) {
    _tipo = _tipo == tipo ? null : tipo;
    return load();
  }

  Future<ActivityResult> create(ActivityInput input) async {
    try {
      final atividade = await _service.create(input);
      unawaited(load()); // atualiza lista e estatísticas
      onChanged?.call();
      return ActivityResult.ok(atividade);
    } on ApiException catch (e) {
      return ActivityResult.failed(e);
    }
  }

  Future<ActivityResult> remove(int id) async {
    try {
      await _service.delete(id);
    } on ApiException catch (e) {
      return ActivityResult.failed(e);
    }
    unawaited(load());
    onChanged?.call();
    return const ActivityResult.ok();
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