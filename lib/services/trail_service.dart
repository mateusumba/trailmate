import '../models/enums.dart';
import '../models/trail.dart';
import 'api_client.dart';
import '../models/trail_input.dart';

/// SERVICE: percursos. Endpoints: GET /routes (com ?q=&tipo=&dificuldade=) e GET /routes/:id.
/// A pesquisa e os filtros são feitos no SERVIDOR (a API já os suporta).
class TrailService {
  TrailService(this._api);
  final ApiClient _api;

  Future<List<Trail>> list({String? query, TrailType? tipo, Difficulty? dificuldade}) async {
    final texto = query?.trim() ?? '';
    final json = await _api.get('/routes', query: {
      if (texto.isNotEmpty) 'q': texto,
      if (tipo != null) 'tipo': tipo.name,
      if (dificuldade != null) 'dificuldade': dificuldade.name,
    });
    return parseTrailList(json);
  }

  Future<Trail> get(int id) async => parseTrail(await _api.get('/routes/$id'));
    /// POST /routes -> 201 com o percurso criado.
  Future<Trail> create(TrailInput input) async => parseTrail(await _api.post('/routes', body: input.toJson()));

  /// PUT /routes/:id -> só o autor (403 caso contrário).
  Future<Trail> update(int id, TrailInput input) async =>
      parseTrail(await _api.put('/routes/$id', body: input.toJson()));

  /// DELETE /routes/:id -> 204. Dá 409 se o percurso já tiver aventuras ou atividades.
  Future<void> delete(int id) async {
    await _api.delete('/routes/$id');
  }
}

/// Converte JSON em modelos; qualquer formato inesperado vira "resposta inválida".
List<Trail> parseTrailList(dynamic json) {
  try {
    return (json as List).map((e) => Trail.fromJson(e as Map<String, dynamic>)).toList();
  } catch (_) {
    throw const ApiException(ApiErrorType.invalidResponse, 'Resposta inválida do servidor.');
  }
}

Trail parseTrail(dynamic json) {
  try {
    return Trail.fromJson(json as Map<String, dynamic>);
  } catch (_) {
    throw const ApiException(ApiErrorType.invalidResponse, 'Resposta inválida do servidor.');
  }
}
