class ActivityInput {
  const ActivityInput({
    required this.data,
    required this.distanciaKm,
    required this.duracaoMin,
    this.routeId,
    this.adventureId,
    this.observacoes,
  });

  final int? routeId;
  final int? adventureId;
  final String data;
  final double distanciaKm;
  final int duracaoMin;
  final String? observacoes;

  Map<String, dynamic> toJson() => {
        if (routeId != null) 'route_id': routeId,
        if (adventureId != null) 'adventure_id': adventureId,
        'data': data,
        'distancia_km': distanciaKm,
        'duracao_min': duracaoMin,
        if (observacoes != null && observacoes!.trim().isNotEmpty) 'observacoes': observacoes!.trim(),
      };
}
