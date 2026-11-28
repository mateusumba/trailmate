import 'package:flutter_test/flutter_test.dart';
import 'package:trailmate/utils/validators.dart';

void main() {
  group('nome', () {
    test('obrigatório e com limites', () {
      expect(Validators.nome(''), isNotNull);
      expect(Validators.nome('  '), isNotNull);
      expect(Validators.nome('A'), isNotNull);
      expect(Validators.nome('A' * 101), isNotNull);
      expect(Validators.nome('Ana'), isNull);
    });
  });

  group('email', () {
    test('formato válido e inválido', () {
      expect(Validators.email(null), isNotNull);
      expect(Validators.email('sem-arroba'), isNotNull);
      expect(Validators.email('a@b'), isNotNull);
      expect(Validators.email('a b@c.pt'), isNotNull);
      expect(Validators.email(' ana@trailmate.pt '), isNull);
    });
  });

  group('palavra-passe', () {
    test('registo: 8+ caracteres, letras e números', () {
      expect(Validators.passwordNova(''), isNotNull);
      expect(Validators.passwordNova('abc123'), isNotNull); // curta
      expect(Validators.passwordNova('abcdefgh'), isNotNull); // sem números
      expect(Validators.passwordNova('12345678'), isNotNull); // sem letras
      expect(Validators.passwordNova('a1' * 37), isNotNull); // 74 caracteres
      expect(Validators.passwordNova('Trail1234'), isNull);
    });

    test('login: só exige preenchimento', () {
      expect(Validators.passwordLogin(''), isNotNull);
      expect(Validators.passwordLogin('x'), isNull);
    });

    test('confirmação tem de coincidir', () {
      expect(Validators.confirmarPassword('', 'Trail1234'), isNotNull);
      expect(Validators.confirmarPassword('Outra1234', 'Trail1234'), isNotNull);
      expect(Validators.confirmarPassword('Trail1234', 'Trail1234'), isNull);
    });
  });
}
