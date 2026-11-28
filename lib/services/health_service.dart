import 'api_client.dart';

/// Verifica se a API está acessível (GET /api/health).
class HealthService {
  HealthService(this._api);
  final ApiClient _api;

  /// true se a API respondeu {"estado":"ok"}. Lança [ApiException] se falhar.
  Future<bool> isOnline() async {
    final json = await _api.get('/health');
    return json is Map && json['estado'] == 'ok';
  }
}
