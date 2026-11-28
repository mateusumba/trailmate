import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:trailmate/main.dart';
import 'package:trailmate/services/api_client.dart';
import 'package:trailmate/services/token_storage.dart';

http.Response _json(Object body, int status) => http.Response.bytes(
      utf8.encode(jsonEncode(body)),
      status,
      headers: {'content-type': 'application/json; charset=utf-8'},
    );

const _userJson = {'id': 1, 'nome': 'Ana Ferreira', 'email': 'ana@trailmate.pt', 'criado_em': '2026-11-01T10:00:00'};

/// Servidor falso: login ok, /users/me ok, tudo o resto 404.
Future<http.Response> _servidor(http.Request req) async {
  switch (req.url.path) {
    case '/api/auth/login':
      return _json({'token': 'tok123', 'user': _userJson}, 200);
    case '/api/users/me':
      return _json(_userJson, 200);
    default:
      return _json({'erro': 'Recurso não encontrado.'}, 404);
  }
}

Future<void> _abrir(
  WidgetTester tester, {
  required Future<http.Response> Function(http.Request) handler,
  required MemoryTokenStorage storage,
}) async {
  tester.view.physicalSize = const Size(800, 1400);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);

  await tester.pumpWidget(TrailMateApp(
    apiClient: ApiClient(baseUrl: 'http://test/api', httpClient: MockClient(handler)),
    tokenStorage: storage,
  ));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('sem sessão mostra o login e valida os campos vazios', (tester) async {
    await _abrir(tester, handler: _servidor, storage: MemoryTokenStorage());

    expect(find.text('Bem-vindo de volta'), findsOneWidget);
    await tester.tap(find.byKey(const Key('login_submit')));
    await tester.pump();

    expect(find.text('Indica o teu email.'), findsOneWidget);
    expect(find.text('Indica a palavra-passe.'), findsOneWidget);
  });

  testWidgets('login válido leva à área principal e guarda o token', (tester) async {
    final storage = MemoryTokenStorage();
    await _abrir(tester, handler: _servidor, storage: storage);

    await tester.enterText(find.byKey(const Key('login_email')), 'ana@trailmate.pt');
    await tester.enterText(find.byKey(const Key('login_password')), 'Trail1234');
    await tester.tap(find.byKey(const Key('login_submit')));
    await tester.pumpAndSettle();

    expect(find.text('Olá, Ana'), findsOneWidget);
    expect(storage.token, 'tok123');
  });

  testWidgets('credenciais erradas mostram a mensagem do servidor', (tester) async {
    await _abrir(
      tester,
      handler: (req) async => _json({'erro': 'Email ou palavra-passe incorretos.'}, 401),
      storage: MemoryTokenStorage(),
    );

    await tester.enterText(find.byKey(const Key('login_email')), 'ana@trailmate.pt');
    await tester.enterText(find.byKey(const Key('login_password')), 'Errada123');
    await tester.tap(find.byKey(const Key('login_submit')));
    await tester.pumpAndSettle();

    expect(find.text('Email ou palavra-passe incorretos.'), findsOneWidget);
    expect(find.text('Bem-vindo de volta'), findsOneWidget);
  });

  testWidgets('recupera a sessão guardada ao abrir a app', (tester) async {
    await _abrir(tester, handler: _servidor, storage: MemoryTokenStorage('guardado'));
    expect(find.text('Olá, Ana'), findsOneWidget);
  });

  testWidgets('token guardado mas expirado volta ao login com aviso', (tester) async {
    final storage = MemoryTokenStorage('expirado');
    await _abrir(
      tester,
      handler: (req) async => _json({'erro': 'Sessão inválida ou expirada.'}, 401),
      storage: storage,
    );

    expect(find.text('Bem-vindo de volta'), findsOneWidget);
    expect(find.text('A tua sessão expirou. Inicia sessão novamente.'), findsOneWidget);
    expect(storage.token, isNull);
  });

  testWidgets('logout pede confirmação e regressa ao login', (tester) async {
    final storage = MemoryTokenStorage('guardado');
    await _abrir(tester, handler: _servidor, storage: storage);

    await tester.tap(find.byTooltip('Terminar sessão'));
    await tester.pumpAndSettle();
    expect(find.text('Terminar sessão?'), findsOneWidget);

    await tester.tap(find.widgetWithText(FilledButton, 'Terminar sessão'));
    await tester.pumpAndSettle();

    expect(find.text('Bem-vindo de volta'), findsOneWidget);
    expect(storage.token, isNull);
  });

  testWidgets('ecrã de registo valida os campos e volta ao login', (tester) async {
    await _abrir(tester, handler: _servidor, storage: MemoryTokenStorage());

    await tester.tap(find.widgetWithText(TextButton, 'Criar conta'));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('register_nome')), findsOneWidget);

    await tester.enterText(find.byKey(const Key('register_password')), 'abc');
    await tester.enterText(find.byKey(const Key('register_confirmar')), 'xyz');
    await tester.tap(find.byKey(const Key('register_submit')));
    await tester.pump();

    expect(find.text('Indica o teu nome.'), findsOneWidget);
    expect(find.text('Indica o teu email.'), findsOneWidget);
    expect(find.text('A palavra-passe deve ter pelo menos 8 caracteres.'), findsOneWidget);
    expect(find.text('As palavras-passe não coincidem.'), findsOneWidget);
  });
}
