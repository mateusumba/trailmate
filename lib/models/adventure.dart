import 'enums.dart';
import 'trail.dart';

class Participant {
  const Participant({required this.id, required this.nome, this.email});

  final int id;
  final String nome;
  final String? email;

  factory Participant.fromJson(Map<String, dynamic> json) => Participant(
        id: (json['id'] as num).toInt(),
        nome: json['nome'] as String,
        email: json['email'] as String?,
      );
}

/// MODEL: aventura planeada. "data_hora" chega como texto local sem fuso
/// (ex.: 2026-12-01T09:30:00) e é lida como hora local.
class Adventure {
  const Adventure({
    required this.id,
    required this.routeId,
    required this.dataHora,
    required this.estado,
    required this.percurso,
    this.notas,
    this.participantes = const [],
  });

  final int id;
  final int routeId;
  final DateTime dataHora;
  final AdventureStatus estado;
  final TrailSummary percurso;
  final String? notas;
  final List<Participant> participantes;

  factory Adventure.fromJson(Map<String, dynamic> json) => Adventure(
        id: (json['id'] as num).toInt(),
        routeId: (json['route_id'] as num).toInt(),
        dataHora: DateTime.parse(json['data_hora'] as String),
        estado: AdventureStatus.fromApi(json['estado'] as String),
        percurso: TrailSummary.fromJson(json['percurso'] as Map<String, dynamic>),
        notas: json['notas'] as String?,
        participantes: ((json['participantes'] as List?) ?? const [])
            .map((p) => Participant.fromJson(p as Map<String, dynamic>))
            .toList(),
      );
}
