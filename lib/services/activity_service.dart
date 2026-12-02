import '../models/activity.dart';
import '../models/activity_input.dart';
import '../models/activity_stats.dart';
import 'api_client.dart';

class ActivityService {
  ActivityService(this._api);
  final ApiClient _api;

  Future<List<Activity>> list({String? tipo, DateTime? de, DateTime? ate}) async {
    final json = await _api.get('/activities', query: {
      if (tipo != null && tipo.isNotEmpty) 'tipo': tipo,
      if (de != null) 'de': _date(de),
      if (ate != null) 'ate': _date(ate),
    });
    try {
      return (json as List).map((e) => Activity.fromJson(e as Map<String, dynamic>)).toList();
    } catch (_) {
      throw _invalid();
    }
  }

  Future<ActivityStats> stats() async {
    final json = await _api.get('/activities/stats');
    try {
      return ActivityStats.fromJson(json as Map<String, dynamic>);
    } catch (_) {
      throw _invalid();
    }
  }

  Future<Activity> create(ActivityInput input) async {
    final json = await _api.post('/activities', body: input.toJson());
    try {
      return Activity.fromJson(json as Map<String, dynamic>);
    } catch (_) {
      throw _invalid();
    }
  }

  Future<void> delete(int id) async {
    await _api.delete('/activities/$id');
  }

  String _date(DateTime d) =>
      '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

  ApiException _invalid() =>
      const ApiException(ApiErrorType.invalidResponse, 'Resposta inválida do servidor.');
}
