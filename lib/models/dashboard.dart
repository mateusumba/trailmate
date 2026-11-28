import 'adventure.dart';
import 'trail.dart';

/// Totais do utilizador (resposta de GET /dashboard -> resumo).
class ActivitySummary {
  const ActivitySummary({required this.totalAtividades, required this.distanciaTotalKm, required this.tempoTotalMin});

  final int totalAtividades;
  final double distanciaTotalKm;
  final int tempoTotalMin;

  factory ActivitySummary.fromJson(Map<String, dynamic> json) => ActivitySummary(
        totalAtividades: (json['total_atividades'] as num).toInt(),
        distanciaTotalKm: (json['distancia_total_km'] as num).toDouble(),
        tempoTotalMin: (json['tempo_total_min'] as num).toInt(),
      );
}

/// MODEL: tudo o que o ecrã inicial mostra, num só pedido (GET /dashboard).
class DashboardData {
  const DashboardData({
    required this.resumo,
    required this.proximasAventuras,
    required this.percursosRecomendados,
  });

  final ActivitySummary resumo;
  final List<Adventure> proximasAventuras;
  final List<Trail> percursosRecomendados;

  factory DashboardData.fromJson(Map<String, dynamic> json) => DashboardData(
        resumo: ActivitySummary.fromJson(json['resumo'] as Map<String, dynamic>),
        proximasAventuras: (json['proximas_aventuras'] as List)
            .map((a) => Adventure.fromJson(a as Map<String, dynamic>))
            .toList(),
        percursosRecomendados: (json['percursos_recomendados'] as List)
            .map((t) => Trail.fromJson(t as Map<String, dynamic>))
            .toList(),
      );
}
