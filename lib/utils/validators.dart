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
}
