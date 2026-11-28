import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:trailmate/controllers/load_status.dart';
import 'package:trailmate/controllers/trail_detail_controller.dart';
import 'package:trailmate/controllers/trails_controller.dart';
import 'package:trailmate/models/enums.dart';
import 'package:trailmate/models/trail.dart';
import 'package:trailmate/services/api_client.dart';
import 'package:trailmate/services/trail_service.dart';

import 'helpers/fake_server.dart';

TrailService _service(FakeServer s) =>
    TrailService(ApiClient(baseUrl: 'http://test/api', httpClient: MockClient(s.handle))..setToken('tok'));

void main() {
  group('TrailsController', () {
    test('load: loading -> loaded com os percursos da API', () async {
      final c = TrailsController(_service(FakeServer()));
      expect(c.status, LoadStatus.loading);
      await c.load();
      expect(c.status, LoadStatus.loaded);
      expect(c.trails.map((t) => t.nome), [
        'Ecopista do Dão',
        'Passadiços do Paiva',
        'Passeio Ribeirinho Belém',
        'Trail Manteigas – Torre',
      ]);
      expect(c.hasFilters, isFalse);
    });

    test('pesquisa e filtros pedem de novo ao servidor', () async {
      final s = FakeServer();
      final c = TrailsController(_service(s));
      await c.load();

      await c.setQuery('lisboa');
      expect(c.trails.map((t) => t.nome), ['Passeio Ribeirinho Belém']);
      expect(c.hasFilters, isTrue);

      await c.clearFilters();
      await c.toggleTipo(TrailType.trail);
      expect(c.trails.single.nome, 'Trail Manteigas – Torre');

      await c.toggleDificuldade(Difficulty.facil); // trail + fácil = nenhum
      expect(c.trails, isEmpty);
      expect(c.status, LoadStatus.loaded);
      expect(s.pedidosRoutes.last, {'tipo': 'trail', 'dificuldade': 'facil'});

      await c.toggleTipo(TrailType.trail); // desativa o filtro
      expect(c.tipo, isNull);
      expect(c.trails.map((t) => t.nome), ['Ecopista do Dão', 'Passeio Ribeirinho Belém']);
    });

    test('setQuery com o mesmo texto não repete o pedido', () async {
      final s = FakeServer();
      final c = TrailsController(_service(s));
      await c.setQuery('dão');
      await c.setQuery(' dão ');
      expect(s.pedidosRoutes, hasLength(1));
    });

    test('erro na primeira carga -> status error; depois de corrigido, recupera', () async {
      final s = FakeServer()..falharPercursos = true;
      final c = TrailsController(_service(s));
      await c.load();
      expect(c.status, LoadStatus.error);
      expect(c.error, 'Erro interno do servidor.');

      s.falharPercursos = false;
      await c.load();
      expect(c.status, LoadStatus.loaded);
      expect(c.error, isNull);
    });

    test('resposta atrasada de uma pesquisa antiga é ignorada', () async {
      final primeira = Completer<http.Response>();
      var n = 0;
      final s = FakeServer();
      final api = ApiClient(
        baseUrl: 'http://test/api',
        httpClient: MockClient((req) {
          n++;
          // o 1.º pedido fica pendente; o 2.º responde logo
          return n == 1 ? primeira.future : s.handle(req);
        }),
      );
      final c = TrailsController(TrailService(api));

      final f1 = c.load(); // lento (todos os percursos)
      final f2 = c.setQuery('lisboa'); // rápido
      await f2;
      expect(c.trails.map((t) => t.nome), ['Passeio Ribeirinho Belém']);

      primeira.complete(await s.handle(http.Request('GET', Uri.parse('http://test/api/routes'))));
      await f1;
      expect(c.trails.map((t) => t.nome), ['Passeio Ribeirinho Belém']); // não foi substituída
    });
  });

  group('TrailDetailController', () {
    Trail antigo() => Trail.fromJson({...fakeTrail(2, 'Nome antigo'), 'is_favorito': false, 'is_dono': false});

    test('refresh atualiza o percurso com os dados do servidor', () async {
      final s = FakeServer();
      final c = TrailDetailController(_service(s), antigo());
      expect(c.trail.nome, 'Nome antigo'); // mostra logo o que recebeu da lista
      await c.refresh();
      expect(c.trail.nome, 'Ecopista do Dão');
      expect(c.error, isNull);
      expect(s.pedidosDetalhe, 1);
    });

    test('percurso entretanto eliminado (404) -> mensagem e dados mantidos', () async {
      final s = FakeServer(trails: []);
      final c = TrailDetailController(_service(s), antigo());
      await c.refresh();
      expect(c.error, 'Este percurso já não está disponível.');
      expect(c.trail.nome, 'Nome antigo');
    });
  });
}
