import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:trailmate/main.dart';
import 'package:trailmate/services/api_client.dart';
import 'package:trailmate/services/token_storage.dart';

import 'helpers/dashboard_fixtures.dart';

http.Response _json(Object body, int status) => http.Response.bytes(
      utf8.encode(jsonEncode(body)),
      status,
      headers: {'content-type': 'application/json; charset=utf-8'},
    );

const _userJson = {'id': 1, 'nome': 'Ana Ferreira', 'email': 'ana@trailmate.pt', 'criado_em': '2026-11-01T10:00:00'};

typedef _Handler = Future<http.Response> Function(http.Request req);

/// Servidor falso: /users/me ok e /dashboard definido pelo teste.
_Handler _servidor(_Handler dashboard, {void Function()? aoPedirDashboard}) => (req) async {
      switch (req.url.path) {
        case '/api/users/me':
          return _json(_userJson, 200);
        case '/api/dashboard':
          aoPedirDashboard?.call();
          return dashboard(req);
        case '/api/routes':
        case '/api/favorites':
        case '/api/adventures': // Etapa 5: a Agenda já pede dados reais à API
          return _json([], 200); // Etapa 4: Explorar e Favoritos já pedem dados reais à API
        default:
          return _json({'erro': 'Recurso não encontrado.'}, 404);
      }
    };

Future<void> _abrir(WidgetTester tester, {required _Handler handler, MemoryTokenStorage? storage}) async {
  tester.view.physicalSize = const Size(800, 1600);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);

  await tester.pumpWidget(TrailMateApp(
    apiClient: ApiClient(baseUrl: 'http://test/api', httpClient: MockClient(handler)),
    tokenStorage: storage ?? MemoryTokenStorage('guardado'),
  ));
  await tester.pumpAndSettle();
}

Finder _naBarra(String texto) => find.descendant(of: find.byType(NavigationBar), matching: find.text(texto));

void main() {
  testWidgets('mostra o dashboard com dados reais da API', (tester) async {
    await _abrir(tester, handler: _servidor((req) async => _json(dashboardJson(), 200)));

    expect(find.text('Olá, Ana'), findsOneWidget);
    // resumo
    expect(find.text('37'), findsOneWidget);
    expect(find.text('147,3 km'), findsOneWidget);
    expect(find.text('30 h 40 min'), findsOneWidget);
    // próxima aventura
    expect(find.text('Passadiços do Paiva'), findsOneWidget);
    expect(find.text('Amanhã · 09:30'), findsOneWidget);
    expect(find.text('2 participantes'), findsOneWidget);
    expect(find.text('Planeada'), findsOneWidget);
    // percurso recomendado
    expect(find.text('Ecopista do Dão'), findsOneWidget);
    expect(find.text('49 km · 4 h'), findsOneWidget);
    expect(find.text('Fácil'), findsOneWidget);
    // navegação inferior com as 5 secções
    for (final s in ['Início', 'Explorar', 'Agenda', 'Favoritos', 'Perfil']) {
      expect(_naBarra(s), findsOneWidget);
    }
  });

  testWidgets('estados vazios quando ainda não há dados', (tester) async {
    await _abrir(tester, handler: _servidor((req) async => _json(dashboardJson(vazio: true), 200)));

    expect(find.text('Ainda não registaste nenhuma atividade.'), findsOneWidget);
    expect(find.text('Sem aventuras planeadas'), findsOneWidget);
    expect(find.text('Sem sugestões de momento'), findsOneWidget);
  });

  testWidgets('erro da API: mostra mensagem e "Tentar de novo" recarrega', (tester) async {
    var falhar = true;
    await _abrir(
      tester,
      handler: _servidor((req) async =>
          falhar ? _json({'erro': 'Erro interno do servidor.'}, 500) : _json(dashboardJson(), 200)),
    );

    expect(find.text('Erro interno do servidor.'), findsOneWidget);
    expect(find.text('Olá, Ana'), findsOneWidget); // o cabeçalho mantém-se
    expect(find.text('Passadiços do Paiva'), findsNothing);

    falhar = false;
    await tester.tap(find.text('Tentar de novo'));
    await tester.pumpAndSettle();
    expect(find.text('Passadiços do Paiva'), findsOneWidget);
  });

  testWidgets('botão Atualizar volta a pedir os dados', (tester) async {
    var pedidos = 0;
    await _abrir(
      tester,
      handler: _servidor((req) async => _json(dashboardJson(), 200), aoPedirDashboard: () => pedidos++),
    );
    expect(pedidos, 1);

    await tester.tap(find.byTooltip('Atualizar'));
    await tester.pumpAndSettle();
    expect(pedidos, 2);
  });

  testWidgets('backend indisponível NÃO termina a sessão', (tester) async {
    final storage = MemoryTokenStorage('guardado');
    await _abrir(
      tester,
      storage: storage,
      handler: _servidor((req) async => throw Exception('offline')),
    );

    expect(find.byType(NavigationBar), findsOneWidget);
    expect(find.textContaining('ligar ao servidor'), findsOneWidget);
    expect(storage.token, 'guardado');
  });

  testWidgets('token inválido (401) no dashboard termina a sessão e volta ao login', (tester) async {
    final storage = MemoryTokenStorage('guardado');
    await _abrir(
      tester,
      storage: storage,
      handler: _servidor((req) async => _json({'erro': 'Sessão inválida ou expirada.'}, 401)),
    );

    expect(find.text('Bem-vindo de volta'), findsOneWidget);
    expect(find.text('A tua sessão expirou. Inicia sessão novamente.'), findsOneWidget);
    expect(find.byType(NavigationBar), findsNothing);
    expect(storage.token, isNull);
  });

  testWidgets('sem sessão não há área privada nem pedidos ao dashboard', (tester) async {
    var pedidos = 0;
    await _abrir(
      tester,
      storage: MemoryTokenStorage(),
      handler: _servidor((req) async => _json(dashboardJson(), 200), aoPedirDashboard: () => pedidos++),
    );

    expect(find.text('Bem-vindo de volta'), findsOneWidget);
    expect(find.byType(NavigationBar), findsNothing);
    expect(pedidos, 0);
  });

  testWidgets('navegação inferior alterna secções e preserva o Início', (tester) async {
    var pedidos = 0;
    await _abrir(
      tester,
      handler: _servidor((req) async => _json(dashboardJson(), 200), aoPedirDashboard: () => pedidos++),
    );

    await tester.tap(_naBarra('Agenda'));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('new_adventure')), findsOneWidget);

    await tester.tap(_naBarra('Explorar'));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('search_field')), findsOneWidget);

    await tester.tap(_naBarra('Favoritos'));
    await tester.pumpAndSettle();
    expect(find.text('Ainda não tens favoritos'), findsOneWidget);

    await tester.tap(_naBarra('Perfil'));
    await tester.pumpAndSettle();
    expect(find.text('ana@trailmate.pt'), findsOneWidget);
    expect(find.text('AF'), findsOneWidget);

    await tester.tap(_naBarra('Início'));
    await tester.pumpAndSettle();
    expect(find.text('Olá, Ana'), findsOneWidget);
    expect(find.text('Passadiços do Paiva'), findsOneWidget);
    expect(pedidos, 1); // voltar ao Início não repete o pedido
  });

  testWidgets('atalhos do dashboard abrem as secções correspondentes', (tester) async {
    await _abrir(tester, handler: _servidor((req) async => _json(dashboardJson(), 200)));

    await tester.tap(find.text('Minha agenda'));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('new_adventure')), findsOneWidget);

    await tester.tap(_naBarra('Início'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Explorar percursos'));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('search_field')), findsOneWidget);

    await tester.tap(_naBarra('Início'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Os meus favoritos'));
    await tester.pumpAndSettle();
    expect(find.text('Ainda não tens favoritos'), findsOneWidget);
  });

  testWidgets('terminar sessão a partir do Perfil', (tester) async {
    final storage = MemoryTokenStorage('guardado');
    await _abrir(tester, storage: storage, handler: _servidor((req) async => _json(dashboardJson(), 200)));

    await tester.tap(_naBarra('Perfil'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Terminar sessão'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'Terminar sessão'));
    await tester.pumpAndSettle();

    expect(find.text('Bem-vindo de volta'), findsOneWidget);
    expect(find.byType(NavigationBar), findsNothing);
    expect(storage.token, isNull);
  });
}
