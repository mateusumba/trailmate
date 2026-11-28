import 'package:flutter_test/flutter_test.dart';
import 'package:http/testing.dart';
import 'package:trailmate/controllers/favorites_controller.dart';
import 'package:trailmate/controllers/load_status.dart';
import 'package:trailmate/models/trail.dart';
import 'package:trailmate/services/api_client.dart';
import 'package:trailmate/services/favorite_service.dart';

import 'helpers/fake_server.dart';

FavoritesController _controller(FakeServer s) => FavoritesController(
      FavoriteService(ApiClient(baseUrl: 'http://test/api', httpClient: MockClient(s.handle))..setToken('tok')),
    );

Trail _trail(int id, {bool favorito = false}) =>
    Trail.fromJson({...fakeTrail(id, 'Percurso $id'), 'is_favorito': favorito, 'is_dono': false});

void main() {
  test('load: lista os favoritos do utilizador (mais recente primeiro)', () async {
    final c = _controller(FakeServer(favoritos: [3, 1]));
    expect(c.status, LoadStatus.loading);
    await c.load();
    expect(c.status, LoadStatus.loaded);
    expect(c.favorites.map((t) => t.id), [3, 1]);
    expect(c.isFavorite(_trail(1)), isTrue);
    expect(c.isFavorite(_trail(2)), isFalse);
  });

  test('toggle adiciona: chama a API, atualiza a lista e o estado', () async {
    final s = FakeServer();
    final c = _controller(s);
    await c.load();
    expect(c.favorites, isEmpty);

    final r = await c.toggle(_trail(2));
    expect(r.outcome, FavoriteOutcome.added);
    expect(s.favoritos, [2]); // guardado no "servidor", não só em memória
    expect(c.favorites.map((t) => t.id), [2]);
    expect(c.isFavorite(_trail(2)), isTrue);
    expect(c.isBusy(2), isFalse);
  });

  test('toggle remove um favorito existente', () async {
    final s = FakeServer(favoritos: [1, 2]);
    final c = _controller(s);
    await c.load();

    final r = await c.toggle(_trail(1, favorito: true));
    expect(r.outcome, FavoriteOutcome.removed);
    expect(s.favoritos, [2]);
    expect(c.favorites.map((t) => t.id), [2]);
    expect(c.isFavorite(_trail(1, favorito: true)), isFalse); // o que aprendeu sobrepõe-se ao is_favorito antigo
  });

  test('erro da API: devolve a mensagem e NÃO altera o estado', () async {
    final s = FakeServer()..falharEscritaFavoritos = true;
    final c = _controller(s);
    await c.load();

    final r = await c.toggle(_trail(2));
    expect(r.outcome, FavoriteOutcome.failed);
    expect(r.message, 'Erro interno do servidor.');
    expect(c.isFavorite(_trail(2)), isFalse);
    expect(c.favorites, isEmpty);
    expect(c.isBusy(2), isFalse);
  });

  test('toggle repetido enquanto há um em curso é ignorado', () async {
    final s = FakeServer();
    final c = _controller(s);
    await c.load();

    final futuros = [c.toggle(_trail(2)), c.toggle(_trail(2))];
    final resultados = await Future.wait(futuros);
    expect(resultados.map((r) => r.outcome), [FavoriteOutcome.added, FavoriteOutcome.ignored]);
    expect(s.favoritos, [2]);
  });

  test('sem lista carregada, isFavorite usa is_favorito do percurso', () {
    final c = _controller(FakeServer());
    expect(c.isFavorite(_trail(5, favorito: true)), isTrue);
    expect(c.isFavorite(_trail(5)), isFalse);
  });

  test('erro ao carregar -> status error; recarregar recupera', () async {
    final s = FakeServer(favoritos: [1])..falharLeituraFavoritos = true;
    final c = _controller(s);
    await c.load();
    expect(c.status, LoadStatus.error);
    expect(c.error, 'Erro interno do servidor.');

    s.falharLeituraFavoritos = false;
    await c.load();
    expect(c.status, LoadStatus.loaded);
    expect(c.favorites.map((t) => t.id), [1]);
  });
}
