// Valores fixos usados pela API (iguais aos ENUM da base de dados).

enum TrailType {
  caminhada('Caminhada'),
  bicicleta('Bicicleta'),
  trail('Trail'),
  passeio('Passeio');

  const TrailType(this.label);
  final String label;

  // Converte o texto da API ("trail") no enum. Lança erro se o valor for desconhecido.
  static TrailType fromApi(String valor) => TrailType.values.byName(valor);
}

enum Difficulty {
  facil('Fácil'),
  moderada('Moderada'),
  dificil('Difícil');

  const Difficulty(this.label);
  final String label;

  static Difficulty fromApi(String valor) => Difficulty.values.byName(valor);
}

enum AdventureStatus {
  planeada('Planeada'),
  concluida('Concluída'),
  cancelada('Cancelada');

  const AdventureStatus(this.label);
  final String label;

  static AdventureStatus fromApi(String valor) => AdventureStatus.values.byName(valor);
}
