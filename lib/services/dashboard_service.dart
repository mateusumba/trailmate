import '../models/dashboard.dart';
import 'api_client.dart';

/// SERVICE: GET /dashboard (resumo, próximas aventuras e percursos recomendados).
class DashboardService {
  DashboardService(this._api);
  final ApiClient _api;

  Future<DashboardData> fetch() async {
    final json = await _api.get('/dashboard');
    try {
      return DashboardData.fromJson(json as Map<String, dynamic>);
    } catch (_) {
      throw const ApiException(ApiErrorType.invalidResponse, 'Resposta inválida do servidor.');
    }
  }
}
