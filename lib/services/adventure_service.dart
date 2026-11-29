import '../models/adventure.dart';
import '../models/adventure_input.dart';
import '../models/enums.dart';
import 'api_client.dart';

/// SERVICE: aventuras do utilizador autenticado. Endpoints reais do backend:
///  GET /adventures?estado=  ·  GET /adventures/:id  ·  POST /adventures  ·  PUT /adventures/:id
///  PATCH /adventures/:id/estado  ·  DELETE /adventures/:id
class AdventureService {
  AdventureService(this._api);
  final ApiClient _api;

  Future<List<Adventure>> list({AdventureStatus? estado}) async {
    final json = await _api.get('/adventures', query: {if (estado != null) 'estado': estado.name});
    try {
      return (json as List).map((e) => Adventure.fromJson(e as Map<String, dynamic>)).toList();
    } catch (_) {
      throw _invalida();
    }
  }

  Future<Adventure> get(int id) async => _um(await _api.get('/adventures/$id'));

  Future<Adventure> create(AdventureInput input) async => _um(await _api.post('/adventures', body: input.toJson()));

  Future<Adventure> update(int id, AdventureInput input) async =>
      _um(await _api.put('/adventures/$id', body: input.toJson()));

  Future<Adventure> setStatus(int id, AdventureStatus estado) async =>
      _um(await _api.patch('/adventures/$id/estado', body: {'estado': estado.name}));

  /// 204 sem corpo.
  Future<void> delete(int id) async {
    await _api.delete('/adventures/$id');
  }

  Adventure _um(dynamic json) {
    try {
      return Adventure.fromJson(json as Map<String, dynamic>);
    } catch (_) {
      throw _invalida();
    }
  }

  ApiException _invalida() => const ApiException(ApiErrorType.invalidResponse, 'Resposta inválida do servidor.');
}
