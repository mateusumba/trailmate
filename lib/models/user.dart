/// MODEL (MVC): utilizador autenticado, tal como a API o devolve
/// ({ id, nome, email, criado_em }). Nunca contém a palavra-passe.
class User {
  const User({required this.id, required this.nome, required this.email, this.criadoEm});

  final int id;
  final String nome;
  final String email;
  final DateTime? criadoEm;

  factory User.fromJson(Map<String, dynamic> json) => User(
        id: (json['id'] as num).toInt(),
        nome: json['nome'] as String,
        email: json['email'] as String,
        criadoEm: DateTime.tryParse('${json['criado_em'] ?? ''}'),
      );

  /// Primeiro nome, para saudações ("Olá, Ana").
  String get primeiroNome {
    final partes = nome.trim().split(RegExp(r'\s+'));
    return partes.isEmpty || partes.first.isEmpty ? nome : partes.first;
  }

  /// Iniciais para o avatar ("Ana Ferreira" -> "AF").
  String get iniciais {
    final partes = nome.trim().split(RegExp(r'\s+')).where((p) => p.isNotEmpty).toList();
    if (partes.isEmpty) return '?';
    if (partes.length == 1) return partes.first[0].toUpperCase();
    return (partes.first[0] + partes.last[0]).toUpperCase();
  }
}
