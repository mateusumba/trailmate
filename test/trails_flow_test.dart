import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/testing.dart';
import 'package:trailmate/main.dart';
import 'package:trailmate/services/api_client.dart';
import 'package:trailmate/services/token_storage.dart';
import 'package:trailmate/views/favorites/favorites_view.dart';
import 'package:trailmate/views/trails/explore_view.dart';
import 'package:trailmate/views/trails/trail_detail_view.dart';

import 'helpers/fake_server.dart';

Future<void> _abrir(WidgetTester tester, FakeServer server, {MemoryTokenStorage? storage}) async {
  tester.view.physicalSize = const Size(1600, 2400);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);

  await tester.pumpWidget(TrailMateApp(
    apiClient: ApiClient(baseUrl: 'http://test/api', httpClient: MockClient(server.handle)),
    tokenStorage: storage ?? MemoryTokenStorage('guardado'),
  ));
  await tester.pumpAndSettle();
}

Finder _naBarra(String texto) => find.descendant(of: find.byType(NavigationBar), matching: find.text(texto));

Future<void> _irPara(WidgetTester tester, String separador) async {
  await tester.tap(_naBarra(separador));
  await tester.pumpAndSettle();
}

Finder _emExplorar(Finder f) => find.descendant(of: find.byType(ExploreView), matching: f);
Finder _emFavoritos(Finder f) => find.descendant(of: find.byType(FavoritesView), matching: f);
Finder _emDetalhe(Finder f) => find.descendant(of: find.byType(TrailDetailView), matching: f);
Finder _coracao(int id, IconData icone) =>
    find.descendant(of: find.byKey(Key('fav_$id')), matching: find.byIcon(icone));

void main() {
  group('Explorar', () {
    testWidgets('lista os percursos devolvidos pela API', (tester) async {
      final server = FakeServer();
      await _abrir(tester, server);
      await _irPara(tester, 'Explorar');

      for (final nome in ['Ecopista do Dão', 'Passadiços do Paiva', 'Passeio Ribeirinho Belém', 'Trail Manteigas – Torre']) {
        expect(_emExplorar(find.text(nome)), findsOneWidget);
      }
      expect(_emExplorar(find.text('4 percursos')), findsOneWidget);
      expect(_emExplorar(find.text('49 km · 4 h')), findsOneWidget);
      expect(_emExplorar(find.text('8,7 km · 3 h')), findsOneWidget);
      expect(_emExplorar(find.text('Arouca')), findsOneWidget);
    });

    testWidgets('mostra o estado de carregamento enquanto a API não responde', (tester) async {
      final porta = Completer<void>();
      final server = FakeServer()..portaPercursos = porta;
      await _abrir(tester, server);

      await tester.tap(_naBarra('Explorar'));
      await tester.pump();
      await tester.pump();
      expect(find.text('A carregar percursos…'), findsOneWidget);

      porta.complete();
      await tester.pumpAndSettle();
      expect(find.text('A carregar percursos…'), findsNothing);
      expect(_emExplorar(find.text('Ecopista do Dão')), findsOneWidget);
    });

    testWidgets('pesquisa por nome pede ao servidor e atualiza a lista', (tester) async {
      final server = FakeServer();
      await _abrir(tester, server);
      await _irPara(tester, 'Explorar');

      await tester.enterText(find.byKey(const Key('search_field')), 'paiva');
      await tester.pump(const Duration(milliseconds: 600));
      await tester.pumpAndSettle();

      expect(server.pedidosRoutes.last, {'q': 'paiva'});
      expect(_emExplorar(find.text('Passadiços do Paiva')), findsOneWidget);
      expect(_emExplorar(find.text('Ecopista do Dão')), findsNothing);
      expect(_emExplorar(find.text('1 percurso')), findsOneWidget);
    });

    testWidgets('filtros por tipo e dificuldade e "Limpar filtros"', (tester) async {
      final server = FakeServer();
      await _abrir(tester, server);
      await _irPara(tester, 'Explorar');

      await tester.tap(find.widgetWithText(FilterChip, 'Bicicleta'));
      await tester.pumpAndSettle();
      expect(server.pedidosRoutes.last, {'tipo': 'bicicleta'});
      expect(_emExplorar(find.text('1 percurso')), findsOneWidget);
      expect(_emExplorar(find.text('Ecopista do Dão')), findsOneWidget);

      await tester.tap(find.widgetWithText(FilterChip, 'Difícil'));
      await tester.pumpAndSettle();
      expect(server.pedidosRoutes.last, {'tipo': 'bicicleta', 'dificuldade': 'dificil'});
      expect(find.text('Nenhum percurso encontrado'), findsOneWidget);

      await tester.tap(find.widgetWithText(OutlinedButton, 'Limpar filtros'));
      await tester.pumpAndSettle();
      expect(server.pedidosRoutes.last, isEmpty);
      expect(_emExplorar(find.text('4 percursos')), findsOneWidget);
    });

    testWidgets('lista vazia quando não existem percursos', (tester) async {
      await _abrir(tester, FakeServer(trails: []));
      await _irPara(tester, 'Explorar');
      expect(find.text('Ainda não há percursos'), findsOneWidget);
    });

    testWidgets('erro da API mostra mensagem e "Tentar de novo" recupera', (tester) async {
      final server = FakeServer()..falharPercursos = true;
      await _abrir(tester, server);
      await _irPara(tester, 'Explorar');

      expect(_emExplorar(find.text('Erro interno do servidor.')), findsOneWidget);

      server.falharPercursos = false;
      await tester.tap(_emExplorar(find.text('Tentar de novo')));
      await tester.pumpAndSettle();
      expect(_emExplorar(find.text('Ecopista do Dão')), findsOneWidget);
    });

    testWidgets('sessão inválida (401) ao listar termina a sessão', (tester) async {
      final server = FakeServer()..percursosNaoAutorizado = true;
      final storage = MemoryTokenStorage('guardado');
      await _abrir(tester, server, storage: storage);
      await _irPara(tester, 'Explorar');

      expect(find.text('Bem-vindo de volta'), findsOneWidget);
      expect(find.byType(NavigationBar), findsNothing);
      expect(storage.token, isNull);
    });
  });

  group('Favoritos a partir do Explorar', () {
    testWidgets('adicionar: grava na API e o coração fica preenchido', (tester) async {
      final server = FakeServer();
      await _abrir(tester, server);
      await _irPara(tester, 'Explorar');
      expect(_coracao(2, Icons.favorite_border), findsOneWidget);

      await tester.tap(find.byKey(const Key('fav_2')));
      await tester.pumpAndSettle();

      expect(server.favoritos, [2]);
      expect(_coracao(2, Icons.favorite), findsOneWidget);
      expect(find.text('Adicionado aos favoritos'), findsWidgets);
    });

    testWidgets('remover: grava na API e o coração fica vazio', (tester) async {
      final server = FakeServer(favoritos: [2]);
      await _abrir(tester, server);
      await _irPara(tester, 'Explorar');
      expect(_coracao(2, Icons.favorite), findsOneWidget);

      await tester.tap(find.byKey(const Key('fav_2')));
      await tester.pumpAndSettle();

      expect(server.favoritos, isEmpty);
      expect(_coracao(2, Icons.favorite_border), findsOneWidget);
      expect(find.text('Removido dos favoritos'), findsWidgets);
    });

    testWidgets('erro da API ao favoritar mostra mensagem e não altera o estado', (tester) async {
      final server = FakeServer()..falharEscritaFavoritos = true;
      await _abrir(tester, server);
      await _irPara(tester, 'Explorar');

      await tester.tap(find.byKey(const Key('fav_2')));
      await tester.pumpAndSettle();

      expect(find.text('Erro interno do servidor.'), findsWidgets);
      expect(_coracao(2, Icons.favorite_border), findsOneWidget);
      expect(server.favoritos, isEmpty);
    });

    testWidgets('o que se guarda no Explorar aparece no separador Favoritos', (tester) async {
      final server = FakeServer();
      await _abrir(tester, server);
      await _irPara(tester, 'Explorar');
      await tester.tap(find.byKey(const Key('fav_3')));
      await tester.pumpAndSettle();

      await _irPara(tester, 'Favoritos');
      expect(_emFavoritos(find.text('Trail Manteigas – Torre')), findsOneWidget);
    });
  });

  group('Detalhe do percurso', () {
    testWidgets('mostra os dados do percurso e pede GET /routes/:id', (tester) async {
      final server = FakeServer();
      await _abrir(tester, server);
      await _irPara(tester, 'Explorar');

      await tester.tap(_emExplorar(find.text('Ecopista do Dão')));
      await tester.pumpAndSettle();

      expect(find.byType(TrailDetailView), findsOneWidget);
      expect(_emDetalhe(find.text('Ecopista do Dão')), findsOneWidget);
      expect(_emDetalhe(find.text('Viseu – Santa Comba Dão')), findsOneWidget);
      expect(_emDetalhe(find.text('49 km')), findsOneWidget);
      expect(_emDetalhe(find.text('4 h')), findsOneWidget);
      expect(_emDetalhe(find.text('Bicicleta')), findsOneWidget);
      expect(_emDetalhe(find.text('Fácil')), findsOneWidget);
      expect(_emDetalhe(find.text('Descrição completa do percurso Ecopista do Dão.')), findsOneWidget);
      expect(_emDetalhe(find.text('Criado por Rui Costa')), findsOneWidget);
      expect(server.pedidosDetalhe, 1);
    });

    testWidgets('percurso do próprio utilizador mostra "O teu percurso"', (tester) async {
      await _abrir(tester, FakeServer());
      await _irPara(tester, 'Explorar');
      await tester.tap(_emExplorar(find.text('Passadiços do Paiva')));
      await tester.pumpAndSettle();
      expect(_emDetalhe(find.text('O teu percurso')), findsOneWidget);
    });

    testWidgets('adicionar e remover favoritos no detalhe e refletir no Explorar', (tester) async {
      final server = FakeServer();
      await _abrir(tester, server);
      await _irPara(tester, 'Explorar');
      await tester.tap(_emExplorar(find.text('Ecopista do Dão')));
      await tester.pumpAndSettle();

      expect(_emDetalhe(find.text('Adicionar aos favoritos')), findsOneWidget);
      await tester.tap(find.byKey(const Key('detail_fav_button')));
      await tester.pumpAndSettle();
      expect(server.favoritos, [2]);
      expect(_emDetalhe(find.text('Remover dos favoritos')), findsOneWidget);

      await tester.tap(find.byType(BackButton));
      await tester.pumpAndSettle();
      expect(_coracao(2, Icons.favorite), findsOneWidget); // mesmo estado na lista

      await tester.tap(_emExplorar(find.text('Ecopista do Dão')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('detail_fav_button')));
      await tester.pumpAndSettle();
      expect(server.favoritos, isEmpty);
      expect(_emDetalhe(find.text('Adicionar aos favoritos')), findsOneWidget);
    });
  });

  group('Separador Favoritos', () {
    testWidgets('lista os favoritos guardados na API', (tester) async {
      await _abrir(tester, FakeServer(favoritos: [3, 1]));
      await _irPara(tester, 'Favoritos');

      expect(_emFavoritos(find.text('Trail Manteigas – Torre')), findsOneWidget);
      expect(_emFavoritos(find.text('Passadiços do Paiva')), findsOneWidget);
      expect(_emFavoritos(find.text('Ecopista do Dão')), findsNothing);
    });

    testWidgets('remover um favorito retira-o da lista e mostra o estado vazio no fim', (tester) async {
      final server = FakeServer(favoritos: [3, 1]);
      await _abrir(tester, server);
      await _irPara(tester, 'Favoritos');

      await tester.tap(find.byKey(const Key('fav_3')));
      await tester.pumpAndSettle();
      expect(server.favoritos, [1]);
      expect(_emFavoritos(find.text('Trail Manteigas – Torre')), findsNothing);

      await tester.tap(find.byKey(const Key('fav_1')));
      await tester.pumpAndSettle();
      expect(server.favoritos, isEmpty);
      expect(find.text('Ainda não tens favoritos'), findsOneWidget);
    });

    testWidgets('estado vazio leva ao Explorar', (tester) async {
      await _abrir(tester, FakeServer());
      await _irPara(tester, 'Favoritos');
      expect(find.text('Ainda não tens favoritos'), findsOneWidget);

      await tester.tap(find.text('Ver percursos'));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('search_field')), findsOneWidget);
    });

    testWidgets('erro ao carregar mostra mensagem e permite tentar de novo', (tester) async {
      final server = FakeServer(favoritos: [2])..falharLeituraFavoritos = true;
      await _abrir(tester, server);
      await _irPara(tester, 'Favoritos');
      expect(_emFavoritos(find.text('Erro interno do servidor.')), findsOneWidget);

      server.falharLeituraFavoritos = false;
      await tester.tap(_emFavoritos(find.text('Tentar de novo')));
      await tester.pumpAndSettle();
      expect(_emFavoritos(find.text('Ecopista do Dão')), findsOneWidget);
    });

    testWidgets('abrir o detalhe a partir dos favoritos', (tester) async {
      await _abrir(tester, FakeServer(favoritos: [2]));
      await _irPara(tester, 'Favoritos');
      await tester.tap(_emFavoritos(find.text('Ecopista do Dão')));
      await tester.pumpAndSettle();

      expect(find.byType(TrailDetailView), findsOneWidget);
      expect(_emDetalhe(find.text('Remover dos favoritos')), findsOneWidget);
    });
  });
}
