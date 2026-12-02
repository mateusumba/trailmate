import 'enums.dart';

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
        id: (json['id'] as num).toInt(),
        routeId: (json['route_id'] as num).toInt(),
        adventureId: (json['adventure_id'] as num?)?.toInt(),
        data: DateTime.parse(json['data'] as String),
        distanciaKm: (json['distancia_km'] as num).toDouble(),
        duracaoMin: (json['duracao_min'] as num).toInt(),
        observacoes: json['observacoes'] as String?,
        percurso: ActivityTrail.fromJson(json['percurso'] as Map<String, dynamic>),
      );
}

class ActivityTrail {
  const ActivityTrail({
    required this.id,
    required this.nome,
    required this.tipo,
    required this.dificuldade,
    required this.localizacao,
    this.imagemUrl,
  });

  final int id;
  final String nome;
  final TrailType tipo;
  final Difficulty dificuldade;
  final String localizacao;
  final String? imagemUrl;

  factory ActivityTrail.fromJson(Map<String, dynamic> json) => ActivityTrail(
        id: (json['id'] as num).toInt(),
        nome: json['nome'] as String,
        tipo: TrailType.fromApi(json['tipo'] as String),
        dificuldade: Difficulty.fromApi(json['dificuldade'] as String),
        localizacao: json['localizacao'] as String,
        imagemUrl: json['imagem_url'] as String?,
      );
}
