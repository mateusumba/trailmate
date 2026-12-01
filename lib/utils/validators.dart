// Validações de formulário (lado da app). Espelham as regras do servidor
// (src/validators do backend) para dar feedback imediato; o servidor volta a validar sempre.
class Validators {
  Validators._();

  static final _email = RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$');

  static String? nome(String? valor) {
    final v = (valor ?? '').trim();
    if (v.isEmpty) return 'Indica o teu nome.';
    if (v.length < 2) return 'O nome deve ter pelo menos 2 caracteres.';
    if (v.length > 100) return 'O nome deve ter no máximo 100 caracteres.';
    return null;
  }

  static String? email(String? valor) {
    final v = (valor ?? '').trim();
    if (v.isEmpty) return 'Indica o teu email.';
    if (v.length > 150 || !_email.hasMatch(v)) return 'Indica um email válido.';
    return null;
  }

  // Registo / alteração: 8–72 caracteres, com letras e números.
  static String? passwordNova(String? valor) {
    final v = valor ?? '';
    if (v.isEmpty) return 'Indica uma palavra-passe.';
    if (v.length < 8) return 'A palavra-passe deve ter pelo menos 8 caracteres.';
    if (v.length > 72) return 'A palavra-passe deve ter no máximo 72 caracteres.';
    if (!RegExp(r'[A-Za-z]').hasMatch(v) || !RegExp(r'\d').hasMatch(v)) {
      return 'A palavra-passe deve conter letras e números.';
    }
    return null;
  }

  // Email opcional (participantes): vazio é aceite; se preenchido tem de ser válido.
  static String? emailOpcional(String? valor) {
    final v = (valor ?? '').trim();
    if (v.isEmpty) return null;
    return (v.length > 150 || !_email.hasMatch(v)) ? 'Indica um email válido.' : null;
  }

  // Nome de participante: uma linha totalmente vazia é ignorada; se houver email, o nome é obrigatório.
  static String? participanteNome(String? nome, String? email) {
    final n = (nome ?? '').trim();
    final e = (email ?? '').trim();
    if (n.isEmpty) return e.isEmpty ? null : 'Indica o nome do participante.';
    if (n.length < 2) return 'O nome deve ter pelo menos 2 caracteres.';
    if (n.length > 100) return 'O nome deve ter no máximo 100 caracteres.';
    return null;
  }

  // Login: só exige que esteja preenchida (não revela regras de força).
  static String? passwordLogin(String? valor) =>
      (valor == null || valor.isEmpty) ? 'Indica a palavra-passe.' : null;

  static String? confirmarPassword(String? valor, String original) {
    if (valor == null || valor.isEmpty) return 'Confirma a palavra-passe.';
    if (valor != original) return 'As palavras-passe não coincidem.';
    return null;
  }
    // ---------- Percurso (espelham backend/src/validators/route.validator.js) ----------

  static String? nomePercurso(String? valor) {
    final v = (valor ?? '').trim();
    if (v.isEmpty) return 'Indica o nome do percurso.';
    if (v.length < 3) return 'O nome deve ter pelo menos 3 caracteres.';
    if (v.length > 120) return 'O nome deve ter no máximo 120 caracteres.';
    return null;
  }

  static String? descricaoPercurso(String? valor) {
    final v = (valor ?? '').trim();
    if (v.isEmpty) return 'Indica a descrição.';
    if (v.length < 10) return 'A descrição deve ter pelo menos 10 caracteres.';
    if (v.length > 2000) return 'A descrição deve ter no máximo 2000 caracteres.';
    return null;
  }

  static String? localizacao(String? valor) {
    final v = (valor ?? '').trim();
    if (v.isEmpty) return 'Indica a localização.';
    if (v.length < 2) return 'A localização deve ter pelo menos 2 caracteres.';
    if (v.length > 150) return 'A localização deve ter no máximo 150 caracteres.';
    return null;
  }

  /// Aceita "12,5" e "12.5". Devolve null se não for um número.
  static double? parseDecimal(String? valor) => double.tryParse((valor ?? '').trim().replaceAll(',', '.'));

  static String? distanciaKm(String? valor) {
    if ((valor ?? '').trim().isEmpty) return 'Indica a distância.';
    final n = parseDecimal(valor);
    if (n == null) return 'Indica um número (ex.: 12,5).';
    if (n < 0.1) return 'A distância deve ser pelo menos 0,1 km.';
    if (n > 1000) return 'A distância deve ser no máximo 1000 km.';
    return null;
  }

  static String? duracaoMin(String? valor) {
    if ((valor ?? '').trim().isEmpty) return 'Indica a duração em minutos.';
    final n = int.tryParse(valor!.trim());
    if (n == null) return 'Indica um número inteiro de minutos.';
    if (n < 1) return 'A duração deve ser pelo menos 1 minuto.';
    if (n > 14400) return 'A duração deve ser no máximo 14400 minutos.';
    return null;
  }

  /// Opcional: vazio é aceite; se preenchido tem de ser um URL http(s).
  static String? imagemUrl(String? valor) {
    final v = (valor ?? '').trim();
    if (v.isEmpty) return null;
    final uri = Uri.tryParse(v);
    final ok = uri != null && (uri.scheme == 'http' || uri.scheme == 'https') && uri.host.isNotEmpty;
    if (!ok || v.length > 500) return 'Indica um URL http(s) válido.';
    return null;
  }

  static String? observacoes(String? valor) =>
      (valor ?? '').trim().length > 1000 ? 'As observações devem ter no máximo 1000 caracteres.' : null;
}
