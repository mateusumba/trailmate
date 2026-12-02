import 'package:flutter/foundation.dart';

import '../models/adventure.dart';
import '../models/adventure_input.dart';
import '../models/enums.dart';
import '../services/adventure_service.dart';
import '../services/api_client.dart';
import 'load_status.dart';

/// Filtros da agenda (o filtro por estado é feito no servidor: GET /adventures?estado=).
enum AgendaFilter {
  planeadas('Planeadas', AdventureStatus.planeada),
  concluidas('Concluídas', AdventureStatus.concluida),
  canceladas('Canceladas', AdventureStatus.cancelada),
  todas('Todas', null);

  const AgendaFilter(this.label, this.estado);
  final String label;
  final AdventureStatus? estado;
}

/// Resultado de uma operação de escrita (criar, editar, mudar estado, eliminar).
class AdventureResult {
  const AdventureResult.ok([this.adventure]) : exception = null;
  const AdventureResult.failed(ApiException this.exception) : adventure = null;

  final Adventure? adventure;
  final ApiException? exception;

  bool get ok => exception == null;
  String? get error => exception?.message;
}

/// CONTROLLER: agenda de aventuras (estado partilhado pela Agenda, detalhe e formulário).
/// Depois de cada alteração bem-sucedida atualiza a lista em memória (sem novo pedido) e
/// avisa [onChanged] (usado para atualizar o Início).
class AdventuresController extends ChangeNotifier {
  AdventuresController(this._service, {this.onChanged});

  final AdventureService _service;
  final VoidCallback? onChanged;

  LoadStatus _status = LoadStatus.loading;
  List<Adventure> _adventures = const [];
  String? _error;
  AgendaFilter _filtro = AgendaFilter.planeadas;
  bool _carregada = false;
  bool _aCarregar = false;
  int _pedido = 0;
  bool _disposed = false;

  LoadStatus get status => _status;
  List<Adventure> get adventures => _adventures;
  String? get error => _error;
  AgendaFilter get filtro => _filtro;
  bool get isRefreshing => _aCarregar;

  /// Carrega a agenda só se ainda não foi carregada (chamado ao abrir o separador).
  Future<void> ensureLoaded() => (_carregada || _aCarregar) ? Future.value() : load();

  Future<void> load() async {
    final meu = ++_pedido;
    _aCarregar = true;
    _error = null;
    if (!_carregada || _status == LoadStatus.error) _status = LoadStatus.loading;
    _notify();

    List<Adventure>? resultado;
    String? erro;
    try {
      resultado = await _service.list(estado: _filtro.estado);
    } on ApiException catch (e) {
      erro = e.message;
    }
    if (meu != _pedido) return; // chegou um pedido mais recente

    _aCarregar = false;
    if (resultado != null) {
      _adventures = resultado;
      _status = LoadStatus.loaded;
      _carregada = true;
    } else {
      _error = erro;
      _status = LoadStatus.error;
    }
    _notify();
  }

  Future<void> setFilter(AgendaFilter novo) {
    if (novo == _filtro) return Future.value();
    _filtro = novo;
    return load();
  }

  Future<AdventureResult> create(AdventureInput input) =>
      _executar(() => _service.create(input), aplicar: true);

  Future<AdventureResult> update(int id, AdventureInput input) =>
      _executar(() => _service.update(id, input), aplicar: true);

  Future<AdventureResult> setStatus(int id, AdventureStatus estado) =>
      _executar(() => _service.setStatus(id, estado), aplicar: true);

  Future<AdventureResult> remove(int id) async {
    try {
      await _service.delete(id);
    } on ApiException catch (e) {
      return AdventureResult.failed(e);
    }
    _adventures = _adventures.where((a) => a.id != id).toList();
    _notify();
    onChanged?.call();
    return const AdventureResult.ok();
  }

  Future<AdventureResult> _executar(Future<Adventure> Function() operacao, {required bool aplicar}) async {
    try {
      final a = await operacao();
      if (aplicar) _aplicar(a);
      onChanged?.call();
      return AdventureResult.ok(a);
    } on ApiException catch (e) {
      return AdventureResult.failed(e);
    }
  }

  // Reflete a aventura guardada na lista em memória, respeitando o filtro ativo.
  void _aplicar(Adventure a) {
    if (!_carregada) return; // a lista ainda não foi pedida: será carregada depois já atualizada
    final lista = _adventures.where((x) => x.id != a.id).toList();
    if (_filtro.estado == null || _filtro.estado == a.estado) lista.add(a);
    lista.sort((x, y) {
      final c = x.dataHora.compareTo(y.dataHora);
      return c != 0 ? c : x.id.compareTo(y.id);
    });
    _adventures = lista;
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
