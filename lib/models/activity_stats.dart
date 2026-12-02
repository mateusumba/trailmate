import 'enums.dart';

class ActivityTypeStats {
  const ActivityTypeStats({
    required this.tipo,
    required this.totalAtividades,
    required this.distanciaKm,
    required this.tempoMin,
  });

  final TrailType tipo;
  final int totalAtividades;
  final double distanciaKm;
  final int tempoMin;

  factory ActivityTypeStats.fromJson(Map<String, dynamic> json) => ActivityTypeStats(
        tipo: TrailType.fromApi(json['tipo'] as String),
        totalAtividades: (json['total_atividades'] as num).toInt(),
        distanciaKm: (json['distancia_km'] as num).toDouble(),
        tempoMin: (json['tempo_min'] as num).toInt(),
      );
}

class ActivityMonthStats {
  const ActivityMonthStats({
    required this.mes,
    required this.totalAtividades,
    required this.distanciaKm,
  });

  final String mes;
  final int totalAtividades;
  final double distanciaKm;

  factory ActivityMonthStats.fromJson(Map<String, dynamic> json) => ActivityMonthStats(
        mes: json['mes'] as String,
        totalAtividades: (json['total_atividades'] as num).toInt(),
        distanciaKm: (json['distancia_km'] as num).toDouble(),
      );
}

class ActivityStats {
  const ActivityStats({
    required this.totalAtividades,
    required this.distanciaTotalKm,
    required this.tempoTotalMin,
    required this.porTipo,
    required this.porMes,
  });

  final int totalAtividades;
  final double distanciaTotalKm;
  final int tempoTotalMin;
  final List<ActivityTypeStats> porTipo;
  final List<ActivityMonthStats> porMes;

  factory ActivityStats.fromJson(Map<String, dynamic> json) => ActivityStats(
        totalAtividades: (json['total_atividades'] as num).toInt(),
        distanciaTotalKm: (json['distancia_total_km'] as num).toDouble(),
        tempoTotalMin: (json['tempo_total_min'] as num).toInt(),
        porTipo: (json['por_tipo'] as List)
            .map((e) => ActivityTypeStats.fromJson(e as Map<String, dynamic>))
            .toList(),
        porMes: (json['por_mes'] as List)
            .map((e) => ActivityMonthStats.fromJson(e as Map<String, dynamic>))
            .toList(),
      );
}
