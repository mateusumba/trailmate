import '../utils/formatters.dart';

/// Dados enviados à API ao registar uma atividade (POST /activities).
/// Indica o percurso (route_id) OU a aventura (adventure_id). Com adventure_id,
/// o servidor usa o percurso da aventura e marca-a como concluída.
class ActivityInput {
  const ActivityInput({
    this.routeId,
    this.adventureId,
    required this.data,
    required this.distanciaKm,
    required this.duracaoMin,
    this.observacoes,
  });

  final int? routeId;
  final int? adventureId;
  final DateTime data;
  final double distanciaKm;
  final int duracaoMin;
  final String? observacoes;

  Map<String, dynamic> toJson() {
    final texto = observacoes?.trim() ?? '';
    return {
      if (adventureId != null) 'adventure_id': adventureId else 'route_id': routeId,
      'data': formatApiDate(data),
      'distancia_km': distanciaKm,
      'duracao_min': duracaoMin,
      'observacoes': texto.isEmpty ? null : texto,
    };
  }
}