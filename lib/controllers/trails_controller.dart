import 'dart:async';
import 'package:flutter/foundation.dart';

import '../models/enums.dart';
import '../models/trail.dart';
import '../services/api_client.dart';
import '../services/trail_service.dart';
import 'load_status.dart';
import '../models/trail_input.dart';

/// Resultado de uma operação de escrita sobre percursos (criar, editar, eliminar).
class TrailResult {
  const TrailResult.ok([this.trail]) : exception = null;
  const TrailResult.failed(ApiException this.exception) : trail = null;

  final Trail? trail;
  final ApiException? exception;

  bool get ok => exception == null;
  String? get error => exception?.message;
}

/// CONTROLLER: separador Explorar. Guarda a lista, a pesquisa e os filtros, e
/// volta a pedir a lista ao servidor sempre que algum deles muda.
class TrailsController extends ChangeNotifier {
    TrailsController(this._service, {this.onChanged});

  final TrailService _service;

  /// Chamado depois de criar/editar/eliminar (a HomeView usa-o para atualizar o Início e os Favoritos).
  final VoidCallback? onChanged;

  LoadStatus _status = LoadStatus.loading;
  List<Trail> _trails = const [];
  String? _error;
  String _query = '';
  TrailType? _tipo;
  Difficulty? _dificuldade;
  bool _aCarregar = false;
  bool _jaCarregou = false;
  int _pedido = 0; // identifica o pedido mais recente (ignora respostas atrasadas)
  bool _disposed = false;

  LoadStatus get status => _status;
  List<Trail> get trails => _trails;
  String? get error => _error;
  String get query => _query;
  TrailType? get tipo => _tipo;
  Difficulty? get dificuldade => _dificuldade;
  bool get isRefreshing => _aCarregar;
  bool get hasFilters => _query.isNotEmpty || _tipo != null || _dificuldade != null;

  Future<void> load() async {
    final meu = ++_pedido;
    _aCarregar = true;
    _error = null;
    if (!_jaCarregou || _status == LoadStatus.error) _status = LoadStatus.loading;
    _notify();

    List<Trail>? resultado;
    String? erro;
    try {
      resultado = await _service.list(query: _query, tipo: _tipo, dificuldade: _dificuldade);
    } on ApiException catch (e) {
      erro = e.message;
    }
    if (meu != _pedido) return; // entretanto o utilizador mudou a pesquisa/filtros

    _aCarregar = false;
    if (resultado != null) {
      _trails = resultado;
      _status = LoadStatus.loaded;
      _jaCarregou = true;
    } else {
      _error = erro;
      _status = LoadStatus.error;
    }
    _notify();
  }

  Future<void> setQuery(String texto) {
    final novo = texto.trim();
    if (novo == _query) return Future.value();
    _query = novo;
    return load();
  }

  /// Carregar no filtro já ativo desativa-o.
  Future<void> toggleTipo(TrailType tipo) {
    _tipo = _tipo == tipo ? null : tipo;
    return load();
  }

  Future<void> toggleDificuldade(Difficulty dificuldade) {
    _dificuldade = _dificuldade == dificuldade ? null : dificuldade;
    return load();
  }

  Future<void> clearFilters() {
    _query = '';
    _tipo = null;
    _dificuldade = null;
    return load();
  }
  Future<TrailResult> create(TrailInput input) => _guardar(() => _service.create(input));

  Future<TrailResult> update(int id, TrailInput input) => _guardar(() => _service.update(id, input));

  Future<TrailResult> remove(int id) async {
    try {
      await _service.delete(id);
    } on ApiException catch (e) {
      return TrailResult.failed(e);
    }
    _trails = _trails.where((t) => t.id != id).toList();
    _notify();
    onChanged?.call();
    return const TrailResult.ok();
  }

  Future<TrailResult> _guardar(Future<Trail> Function() operacao) async {
    try {
      final trail = await operacao();
      unawaited(load()); // volta a pedir a lista (mantém a pesquisa e os filtros ativos)
      onChanged?.call();
      return TrailResult.ok(trail);
    } on ApiException catch (e) {
      return TrailResult.failed(e);
    }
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