import 'enums.dart';

/// MODEL: percurso completo (resposta de /routes e /dashboard -> percursos_recomendados).
class Trail {
  const Trail({
    required this.id,
    required this.userId,
    required this.nome,
    required this.descricao,
    required this.localizacao,
    required this.distanciaKm,
    required this.duracaoMin,
    required this.dificuldade,
    required this.tipo,
    this.imagemUrl,
    this.autorNome = '',
    this.isFavorito = false,
    this.isDono = false,
  });

  final int id;
  final int userId;
  final String nome;
  final String descricao;
  final String localizacao;
  final double distanciaKm;
  final int duracaoMin;
  final Difficulty dificuldade;
  final TrailType tipo;
  final String? imagemUrl;
  final String autorNome;
  final bool isFavorito;
  final bool isDono;

  factory Trail.fromJson(Map<String, dynamic> json) => Trail(
        id: (json['id'] as num).toInt(),
        userId: (json['user_id'] as num).toInt(),
        nome: json['nome'] as String,
        descricao: json['descricao'] as String,
        localizacao: json['localizacao'] as String,
        distanciaKm: (json['distancia_km'] as num).toDouble(),
        duracaoMin: (json['duracao_min'] as num).toInt(),
        dificuldade: Difficulty.fromApi(json['dificuldade'] as String),
        tipo: TrailType.fromApi(json['tipo'] as String),
        imagemUrl: json['imagem_url'] as String?,
        autorNome: (json['autor_nome'] as String?) ?? '',
        isFavorito: json['is_favorito'] == true,
        isDono: json['is_dono'] == true,
      );
}

/// MODEL: resumo do percurso que vem dentro de cada aventura ("percurso": {...}).
class TrailSummary {
  const TrailSummary({
    required this.id,
    required this.nome,
    required this.localizacao,
    required this.distanciaKm,
    required this.duracaoMin,
    required this.dificuldade,
    required this.tipo,
    this.imagemUrl,
  });

  final int id;
  final String nome;
  final String localizacao;
  final double distanciaKm;
  final int duracaoMin;
  final Difficulty dificuldade;
  final TrailType tipo;
  final String? imagemUrl;

  factory TrailSummary.fromJson(Map<String, dynamic> json) => TrailSummary(
        id: (json['id'] as num).toInt(),
        nome: json['nome'] as String,
        localizacao: json['localizacao'] as String,
        distanciaKm: (json['distancia_km'] as num).toDouble(),
        duracaoMin: (json['duracao_min'] as num).toInt(),
        dificuldade: Difficulty.fromApi(json['dificuldade'] as String),
        tipo: TrailType.fromApi(json['tipo'] as String),
        imagemUrl: json['imagem_url'] as String?,
      );
}
