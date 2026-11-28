import '../models/trail.dart';
import 'api_client.dart';
import 'trail_service.dart';

/// SERVICE: favoritos do utilizador autenticado (o servidor identifica-o pelo token).
/// Endpoints: GET /favorites, POST /favorites/:routeId, DELETE /favorites/:routeId.
class FavoriteService {
  FavoriteService(this._api);
  final ApiClient _api;

  Future<List<Trail>> list() async => parseTrailList(await _api.get('/favorites'));

  /// Devolve o percurso já com is_favorito = true (201 se novo, 200 se já era favorito).
  Future<Trail> add(int routeId) async => parseTrail(await _api.post('/favorites/$routeId'));

  /// 204 sem corpo. Remover um percurso que não é favorito não dá erro.
  Future<void> remove(int routeId) async {
    await _api.delete('/favorites/$routeId');
  }
}
