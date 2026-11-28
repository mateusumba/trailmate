import 'package:flutter/foundation.dart';

import '../models/trail.dart';
import '../services/api_client.dart';
import '../services/favorite_service.dart';
import 'load_status.dart';

enum FavoriteOutcome { added, removed, failed, ignored }

class FavoriteResult {
  const FavoriteResult(this.outcome, [this.message]);
  final FavoriteOutcome outcome;
  final String? message;
}

/// CONTROLLER: favoritos do utilizador. É a ÚNICA fonte de verdade sobre "este percurso é favorito?",
/// partilhada pelo Explorar, pelo detalhe e pelo separador Favoritos (todos mostram o mesmo estado).
/// Os favoritos vivem na base de dados (via API): nada é guardado só localmente.
class FavoritesController extends ChangeNotifier {
  FavoritesController(this._service);

  final FavoriteService _service;

  LoadStatus _status = LoadStatus.loading;
  List<Trail> _favorites = const [];
  String? _error;
  final Map<int, bool> _conhecidos = {}; // id do percurso -> é favorito? (aprendido das respostas da API)
  final Set<int> _ocupados = {};
  Future<void>? _emCurso;
  bool _disposed = false;

  LoadStatus get status => _status;
  List<Trail> get favorites => _favorites;
  String? get error => _error;
  bool isBusy(int routeId) => _ocupados.contains(routeId);

  /// Estado atual: o que já aprendemos nesta sessão, ou o que o servidor disse na lista do percurso.
  bool isFavorite(Trail trail) => _conhecidos[trail.id] ?? trail.isFavorito;

  Future<void> load() => _emCurso ??= _carregar();

  Future<void> _carregar() async {
    if (_favorites.isEmpty && _status != LoadStatus.loaded) _status = LoadStatus.loading;
    _error = null;
    _notify();
    try {
      _favorites = await _service.list();
      _conhecidos.removeWhere((_, favorito) => favorito); // recomeça a partir da verdade do servidor
      for (final t in _favorites) {
        _conhecidos[t.id] = true;
      }
      _status = LoadStatus.loaded;
    } on ApiException catch (e) {
      _error = e.message;
      _status = _favorites.isEmpty ? LoadStatus.error : LoadStatus.loaded;
    } finally {
      _emCurso = null;
    }
    _notify();
  }

  /// Adiciona ou remove (conforme o estado atual). Só altera o estado depois de a API confirmar.
  Future<FavoriteResult> toggle(Trail trail) async {
    final id = trail.id;
    if (_ocupados.contains(id)) return const FavoriteResult(FavoriteOutcome.ignored);

    final adicionar = !isFavorite(trail);
    _ocupados.add(id);
    _notify();
    try {
      if (adicionar) {
        final guardado = await _service.add(id);
        _conhecidos[id] = true;
        _favorites = [guardado, ..._favorites.where((f) => f.id != id)];
        return const FavoriteResult(FavoriteOutcome.added);
      } else {
        await _service.remove(id);
        _conhecidos[id] = false;
        _favorites = _favorites.where((f) => f.id != id).toList();
        return const FavoriteResult(FavoriteOutcome.removed);
      }
    } on ApiException catch (e) {
      return FavoriteResult(FavoriteOutcome.failed, e.message);
    } finally {
      _ocupados.remove(id);
      _notify();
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
