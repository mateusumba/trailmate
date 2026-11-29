import '../utils/formatters.dart';

class ParticipantInput {
  const ParticipantInput({required this.nome, this.email});

  final String nome;
  final String? email;

  Map<String, dynamic> toJson() => {
        'nome': nome,
        if (email != null && email!.trim().isNotEmpty) 'email': email!.trim(),
      };
}

/// Dados enviados à API ao criar (POST) ou editar (PUT) uma aventura.
/// Campos aceites pelo backend: route_id, data_hora, notas, participantes (e estado, opcional).
/// Num PUT a lista de participantes SUBSTITUI a anterior.
class AdventureInput {
  const AdventureInput({
    required this.routeId,
    required this.dataHora,
    this.notas,
    this.participantes = const [],
  });

  final int routeId;
  final DateTime dataHora;
  final String? notas;
  final List<ParticipantInput> participantes;

  Map<String, dynamic> toJson() {
    final texto = notas?.trim() ?? '';
    return {
      'route_id': routeId,
      'data_hora': formatApiDateTime(dataHora),
      'notas': texto.isEmpty ? null : texto,
      'participantes': participantes.map((p) => p.toJson()).toList(),
    };
  }
}
