import 'package:flutter_test/flutter_test.dart';
import 'package:http/testing.dart';
import 'package:trailmate/models/enums.dart';
import 'package:trailmate/services/api_client.dart';
import 'package:trailmate/services/favorite_service.dart';
import 'package:trailmate/services/trail_service.dart';

import 'helpers/fake_server.dart';

({ApiClient api, FakeServer server}) _build({FakeServer? server}) {
  final s = server ?? FakeServer();
  final api = ApiClient(baseUrl: 'http://test/api', httpClient: MockClient(s.handle))..setToken('tok');
  return (api: api, server: s);
}

void main() {
  group('TrailService', () {
    test('list sem filtros -> GET /routes sem parâmetros', () async {
      final t = _build();
      final lista = await TrailService(t.api).list();
      expect(lista.map((e) => e.nome), hasLength(4));
      expect(t.server.pedidosRoutes.single, isEmpty);
    });

    test('list envia q, tipo e dificuldade como a API espera', () async {
      final t = _build();
      final lista = await TrailService(t.api).list(query: '  paiva ', tipo: TrailType.caminhada, dificuldade: Difficulty.moderada);
      expect(t.server.pedidosRoutes.single, {'q': 'paiva', 'tipo': 'caminhada', 'dificuldade': 'moderada'});
      expect(lista.single.nome, 'Passadiços do Paiva');
      expect(lista.single.isDono, isTrue);
      expect(lista.single.distanciaKm, 8.7);
    });

    test('pesquisa vazia não envia q', () async {
      final t = _build();
      await TrailService(t.api).list(query: '   ');
      expect(t.server.pedidosRoutes.single, isEmpty);
    });

    test('get devolve o percurso; 404 lança ApiException.notFound', () async {
      final t = _build();
      final service = TrailService(t.api);
      expect((await service.get(2)).nome, 'Ecopista do Dão');
      await expectLater(
        service.get(999),
        throwsA(isA<ApiException>().having((e) => e.type, 'type', ApiErrorType.notFound)),
      );
    });

    test('resposta que não é uma lista -> resposta inválida', () async {
      final api = ApiClient(baseUrl: 'http://test/api', httpClient: MockClient((_) async => jsonResponse({'a': 1}, 200)));
      await expectLater(
        TrailService(api).list(),
        throwsA(isA<ApiException>().having((e) => e.type, 'type', ApiErrorType.invalidResponse)),
      );
    });
  });

  group('FavoriteService', () {
    test('list, add (201 e 200) e remove (204)', () async {
      final t = _build(server: FakeServer(favoritos: [2]));
      final service = FavoriteService(t.api);

      expect((await service.list()).map((e) => e.id), [2]);

      final novo = await service.add(3);
      expect(novo.id, 3);
      expect(novo.isFavorito, isTrue);
      expect(t.server.favoritos, [3, 2]);

      await service.add(3); // já era favorito: continua sem erro
      expect(t.server.favoritos, [3, 2]);

      await service.remove(2);
      expect(t.server.favoritos, [3]);
    });

    test('add de percurso inexistente -> 404', () async {
      final t = _build();
      await expectLater(
        FavoriteService(t.api).add(999),
        throwsA(isA<ApiException>().having((e) => e.type, 'type', ApiErrorType.notFound)),
      );
    });
  });
}
