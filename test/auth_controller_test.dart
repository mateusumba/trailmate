import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:trailmate/controllers/auth_controller.dart';
import 'package:trailmate/services/api_client.dart';
import 'package:trailmate/services/auth_service.dart';
import 'package:trailmate/services/token_storage.dart';

http.Response _json(Object body, int status) => http.Response.bytes(
      utf8.encode(jsonEncode(body)),
      status,
      headers: {'content-type': 'application/json; charset=utf-8'},
    );

const _userJson = {'id': 1, 'nome': 'Ana Ferreira', 'email': 'ana@trailmate.pt', 'criado_em': '2026-11-01T10:00:00'};
final _sucesso = {'token': 'tok123', 'user': _userJson};

typedef _Handler = Future<http.Response> Function(http.Request req);

({AuthController auth, MemoryTokenStorage storage, ApiClient api}) _build(_Handler handler, {String? token}) {
  final storage = MemoryTokenStorage(token);
  final api = ApiClient(baseUrl: 'http://test/api', httpClient: MockClient(handler));
  return (auth: AuthController(AuthService(api, storage)), storage: storage, api: api);
}

void main() {
  group('login', () {
    test('sucesso: autentica, guarda o token e configura o ApiClient', () async {
      final t = _build((req) async => _json(_sucesso, 200));
      await t.auth.restoreSession();
      expect(t.auth.status, AuthStatus.unauthenticated);

      final ok = await t.auth.login('ana@trailmate.pt', 'Trail1234');
      expect(ok, isTrue);
      expect(t.auth.status, AuthStatus.authenticated);
      expect(t.auth.user?.nome, 'Ana Ferreira');
      expect(t.auth.user?.primeiroNome, 'Ana');
      expect(t.storage.token, 'tok123');
      expect(t.api.hasToken, isTrue);
    });

    test('credenciais inválidas (401): mostra erro e não guarda nada', () async {
      final t = _build((req) async => _json({'erro': 'Email ou palavra-passe incorretos.'}, 401));
      await t.auth.restoreSession();

      final ok = await t.auth.login('ana@trailmate.pt', 'errada');
      expect(ok, isFalse);
      expect(t.auth.error, 'Email ou palavra-passe incorretos.');
      expect(t.auth.status, AuthStatus.unauthenticated);
      expect(t.storage.token, isNull);
      expect(t.auth.notice, isNull); // um login falhado não é "sessão expirada"
    });

    test('falha de rede: mensagem de ligação', () async {
      final t = _build((req) async => throw Exception('sem rede'));
      await t.auth.restoreSession();
      expect(await t.auth.login('a@b.pt', 'Trail1234'), isFalse);
      expect(t.auth.error, contains('ligar ao servidor'));
    });
  });

  group('registo', () {
    test('envia os campos esperados pela API e autentica', () async {
      Map<String, dynamic>? corpo;
      String? caminho;
      final t = _build((req) async {
        caminho = req.url.path;
        corpo = jsonDecode(req.body) as Map<String, dynamic>;
        return _json(_sucesso, 201);
      });
      final ok = await t.auth.register(
        nome: 'Ana Ferreira',
        email: 'ana@trailmate.pt',
        password: 'Trail1234',
        confirmarPassword: 'Trail1234',
      );
      expect(ok, isTrue);
      expect(caminho, '/api/auth/register');
      expect(corpo, {
        'nome': 'Ana Ferreira',
        'email': 'ana@trailmate.pt',
        'password': 'Trail1234',
        'confirmar_password': 'Trail1234',
      });
      expect(t.auth.status, AuthStatus.authenticated);
      expect(t.storage.token, 'tok123');
    });

    test('email repetido (409) aparece no campo email', () async {
      final t = _build((req) async => _json({'erro': 'Já existe uma conta com este email.'}, 409));
      final ok = await t.auth.register(nome: 'Ana', email: 'a@b.pt', password: 'Trail1234', confirmarPassword: 'Trail1234');
      expect(ok, isFalse);
      expect(t.auth.fieldError('email'), 'Já existe uma conta com este email.');
      expect(t.auth.error, isNull);
    });

    test('erros de validação do servidor (400) ficam associados aos campos', () async {
      final t = _build((req) async => _json({
            'erro': 'Dados inválidos.',
            'detalhes': [
              {'campo': 'nome', 'mensagem': 'O nome deve ter pelo menos 2 caracteres.'},
            ],
          }, 400));
      await t.auth.register(nome: 'A', email: 'a@b.pt', password: 'Trail1234', confirmarPassword: 'Trail1234');
      expect(t.auth.error, 'Dados inválidos.');
      expect(t.auth.fieldError('nome'), contains('pelo menos 2'));

      t.auth.clearMessages();
      expect(t.auth.error, isNull);
      expect(t.auth.fieldError('nome'), isNull);
    });
  });

  group('sessão', () {
    test('sem token guardado -> unauthenticated, sem pedidos à API', () async {
      var pedidos = 0;
      final t = _build((req) async {
        pedidos++;
        return _json({}, 200);
      });
      await t.auth.restoreSession();
      expect(t.auth.status, AuthStatus.unauthenticated);
      expect(pedidos, 0);
    });

    test('token válido guardado -> recupera a sessão (GET /users/me com Bearer)', () async {
      String? auth;
      final t = _build((req) async {
        auth = req.headers['Authorization'];
        return _json(_userJson, 200);
      }, token: 'guardado');
      await t.auth.restoreSession();
      expect(t.auth.status, AuthStatus.authenticated);
      expect(t.auth.user?.email, 'ana@trailmate.pt');
      expect(auth, 'Bearer guardado');
    });

    test('token expirado (401) -> limpa o token e avisa', () async {
      final t = _build((req) async => _json({'erro': 'Sessão inválida ou expirada.'}, 401), token: 'velho');
      await t.auth.restoreSession();
      expect(t.auth.status, AuthStatus.unauthenticated);
      expect(t.storage.token, isNull);
      expect(t.api.hasToken, isFalse);
      expect(t.auth.notice, contains('sessão expirou'));
    });

    test('API em baixo no arranque -> unavailable e o token mantém-se', () async {
      final t = _build((req) async => throw Exception('offline'), token: 'guardado');
      await t.auth.restoreSession();
      expect(t.auth.status, AuthStatus.unavailable);
      expect(t.auth.error, isNotNull);
      expect(t.storage.token, 'guardado');
    });

    test('logout limpa estado, token guardado e token do cliente', () async {
      final t = _build((req) async => _json(_sucesso, 200));
      await t.auth.restoreSession();
      await t.auth.login('ana@trailmate.pt', 'Trail1234');

      await t.auth.logout();
      expect(t.auth.status, AuthStatus.unauthenticated);
      expect(t.auth.user, isNull);
      expect(t.storage.token, isNull);
      expect(t.api.hasToken, isFalse);
    });

    test('401 num pedido autenticado a meio da sessão termina a sessão', () async {
      final t = _build((req) async {
        if (req.url.path == '/api/auth/login') return _json(_sucesso, 200);
        return _json({'erro': 'Sessão inválida ou expirada.'}, 401);
      });
      await t.auth.restoreSession();
      await t.auth.login('ana@trailmate.pt', 'Trail1234');
      expect(t.auth.status, AuthStatus.authenticated);

      await expectLater(t.api.get('/routes'), throwsA(isA<ApiException>()));
      expect(t.auth.status, AuthStatus.unauthenticated);
      expect(t.storage.token, isNull);
      expect(t.auth.notice, contains('sessão expirou'));
    });
  });
}
