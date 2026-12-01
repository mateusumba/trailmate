import 'enums.dart';

// A API devolve números; estes auxiliares também aceitam texto, por segurança.
double _decimal(dynamic v) => v is num ? v.toDouble() : double.parse('$v');
int _inteiro(dynamic v) => v is num ? v.toInt() : int.parse('$v');

/// MODEL: resumo do percurso que vem dentro de cada atividade ("percurso": {...}).
class ActivityTrail {
  const ActivityTrail({
    required this.id,
    required this.nome,
    required this.localizacao,
    required this.tipo,
    required this.dificuldade,
    this.imagemUrl,
  });

  final int id;
  final String nome;
  final String localizacao;
  final TrailType tipo;
  final Difficulty dificuldade;
  final String? imagemUrl;

  factory ActivityTrail.fromJson(Map<String, dynamic> json) => ActivityTrail(
        id: _inteiro(json['id']),
        nome: json['nome'] as String,
        localizacao: json['localizacao'] as String,
        tipo: TrailType.fromApi(json['tipo'] as String),
        dificuldade: Difficulty.fromApi(json['dificuldade'] as String),
        imagemUrl: json['imagem_url'] as String?,
      );
}

/// MODEL: atividade registada (uma saída já feita). "data" chega como "2026-11-20".
class Activity {
  const Activity({
    required this.id,
    required this.routeId,
    required this.data,
    required this.distanciaKm,
    required this.duracaoMin,
    required this.percurso,
    this.adventureId,
    this.observacoes,
  });

  final int id;
  final int routeId;
  final int? adventureId;
  final DateTime data;
  final double distanciaKm;
  final int duracaoMin;
  final String? observacoes;
  final ActivityTrail percurso;

  factory Activity.fromJson(Map<String, dynamic> json) => Activity(
        id: _inteiro(json['id']),
        routeId: _inteiro(json['route_id']),
        adventureId: json['adventure_id'] == null ? null : _inteiro(json['adventure_id']),
        data: DateTime.parse((json['data'] as String).substring(0, 10)),
        distanciaKm: _decimal(json['distancia_km']),
        duracaoMin: _inteiro(json['duracao_min']),
        observacoes: json['observacoes'] as String?,
        percurso: ActivityTrail.fromJson(json['percurso'] as Map<String, dynamic>),
      );
}

/// Totais de um tipo de atividade (GET /activities/stats -> por_tipo).
class TypeStat {
  const TypeStat({
    required this.tipo,
    required this.totalAtividades,
    required this.distanciaKm,
    required this.tempoMin,
  });

  final TrailType tipo;
  final int totalAtividades;
  final double distanciaKm;
  final int tempoMin;

  factory TypeStat.fromJson(Map<String, dynamic> json) => TypeStat(
        tipo: TrailType.fromApi(json['tipo'] as String),
        totalAtividades: _inteiro(json['total_atividades']),
        distanciaKm: _decimal(json['distancia_km']),
        tempoMin: _inteiro(json['tempo_min']),
      );
}

/// Distância de um mês (GET /activities/stats -> por_mes). "mes" tem o formato "2026-11".
class MonthStat {
  const MonthStat({required this.mes, required this.totalAtividades, required this.distanciaKm});

  final String mes;
  final int totalAtividades;
  final double distanciaKm;

  factory MonthStat.fromJson(Map<String, dynamic> json) => MonthStat(
        mes: json['mes'] as String,
        totalAtividades: _inteiro(json['total_atividades']),
        distanciaKm: _decimal(json['distancia_km']),
      );
}

/// MODEL: estatísticas pessoais (GET /activities/stats).
class ActivityStats {
  const ActivityStats({
    required this.totalAtividades,
    required this.distanciaTotalKm,
    required this.tempoTotalMin,
    this.porTipo = const [],
    this.porMes = const [],
  });

  static const empty = ActivityStats(totalAtividades: 0, distanciaTotalKm: 0, tempoTotalMin: 0);

  final int totalAtividades;
  final double distanciaTotalKm;
  final int tempoTotalMin;
  final List<TypeStat> porTipo;
  final List<MonthStat> porMes;

  factory ActivityStats.fromJson(Map<String, dynamic> json) => ActivityStats(
        totalAtividades: _inteiro(json['total_atividades']),
        distanciaTotalKm: _decimal(json['distancia_total_km']),
        tempoTotalMin: _inteiro(json['tempo_total_min']),
        porTipo: ((json['por_tipo'] as List?) ?? const [])
            .map((e) => TypeStat.fromJson(e as Map<String, dynamic>))
            .toList(),
        porMes: ((json['por_mes'] as List?) ?? const [])
            .map((e) => MonthStat.fromJson(e as Map<String, dynamic>))
            .toList(),
      );
}