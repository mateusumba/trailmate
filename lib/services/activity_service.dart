import '../models/activity.dart';
import '../models/activity_input.dart';
import '../models/enums.dart';
import 'api_client.dart';

/// SERVICE: atividades registadas do utilizador autenticado. Endpoints reais do backend:
///  GET /activities?tipo=  ·  GET /activities/stats  ·  POST /activities  ·  DELETE /activities/:id
class ActivityService {
  ActivityService(this._api);
  final ApiClient _api;

  Future<List<Activity>> list({TrailType? tipo}) async {
    final json = await _api.get('/activities', query: {if (tipo != null) 'tipo': tipo.name});
    try {
      return (json as List).map((e) => Activity.fromJson(e as Map<String, dynamic>)).toList();
    } catch (_) {
      throw _invalida();
    }
  }

  Future<ActivityStats> stats() async {
    final json = await _api.get('/activities/stats');
    try {
      return ActivityStats.fromJson(json as Map<String, dynamic>);
    } catch (_) {
      throw _invalida();
    }
  }

  Future<Activity> create(ActivityInput input) async {
    final json = await _api.post('/activities', body: input.toJson());
    try {
      return Activity.fromJson(json as Map<String, dynamic>);
    } catch (_) {
      throw _invalida();
    }
  }

  /// 204 sem corpo.
  Future<void> delete(int id) async {
    await _api.delete('/activities/$id');
  }

  ApiException _invalida() => const ApiException(ApiErrorType.invalidResponse, 'Resposta inválida do servidor.');
}