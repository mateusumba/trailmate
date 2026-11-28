/// Validações de formulário (lado da app). Espelham as regras do servidor
/// (src/validators do backend) para dar feedback imediato; o servidor volta a validar sempre.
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

  /// Registo / alteração: 8–72 caracteres, com letras e números.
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

  /// Login: só exige que esteja preenchida (não revela regras de força).
  static String? passwordLogin(String? valor) =>
      (valor == null || valor.isEmpty) ? 'Indica a palavra-passe.' : null;

  static String? confirmarPassword(String? valor, String original) {
    if (valor == null || valor.isEmpty) return 'Confirma a palavra-passe.';
    if (valor != original) return 'As palavras-passe não coincidem.';
    return null;
  }
}
