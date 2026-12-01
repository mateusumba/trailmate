import 'enums.dart';

/// MODEL: dados enviados à API ao criar (POST /routes) ou editar (PUT /routes/:id) um percurso.
/// Num PUT todos os campos são substituídos.
class TrailInput {
  const TrailInput({
    required this.nome,
    required this.descricao,
    required this.localizacao,
    required this.distanciaKm,
    required this.duracaoMin,
    required this.dificuldade,
    required this.tipo,
    this.imagemUrl,
  });

  final String nome;
  final String descricao;
  final String localizacao;
  final double distanciaKm;
  final int duracaoMin;
  final Difficulty dificuldade;
  final TrailType tipo;
  final String? imagemUrl;

  Map<String, dynamic> toJson() {
    final imagem = imagemUrl?.trim() ?? '';
    return {
      'nome': nome.trim(),
      'descricao': descricao.trim(),
      'localizacao': localizacao.trim(),
      'distancia_km': distanciaKm,
      'duracao_min': duracaoMin,
      'dificuldade': dificuldade.name,
      'tipo': tipo.name,
      'imagem_url': imagem.isEmpty ? null : imagem,
    };
  }
}