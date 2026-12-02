import 'package:flutter_test/flutter_test.dart';
import 'package:http/testing.dart';
import 'package:trailmate/models/activity_input.dart';
import 'package:trailmate/services/activity_service.dart';
import 'package:trailmate/services/api_client.dart';

import 'helpers/fake_server.dart';

void main() {
  test('regista, lista, calcula estatísticas e elimina uma atividade', () async {
    final server = FakeServer();
    final api = ApiClient(baseUrl: 'http://test/api', httpClient: MockClient(server.handle))..setToken('tok');
    final service = ActivityService(api);

    final created = await service.create(const ActivityInput(
      routeId: 1,
      data: '2026-12-01',
      distanciaKm: 8.2,
      duracaoMin: 95,
      observacoes: 'Percurso concluído.',
    ));

    expect(created.id, 500);
    expect(created.percurso.nome, 'Passadiços do Paiva');

    final list = await service.list(tipo: 'caminhada');
    expect(list, hasLength(1));
    expect(list.single.distanciaKm, 8.2);

    final stats = await service.stats();
    expect(stats.totalAtividades, 1);
    expect(stats.distanciaTotalKm, 8.2);
    expect(stats.tempoTotalMin, 95);
    expect(stats.porTipo.single.tipo.name, 'caminhada');

    await service.delete(created.id);
    expect(await service.list(), isEmpty);
    api.dispose();
  });

  test('atividade ligada a uma aventura conclui a aventura', () async {
    final server = FakeServer(
      adventures: [
        fakeAdventure(10, 1, DateTime(2026, 12, 3, 10), estado: 'planeada'),
      ],
    );
    final api = ApiClient(baseUrl: 'http://test/api', httpClient: MockClient(server.handle))..setToken('tok');
    final service = ActivityService(api);

    await service.create(const ActivityInput(
      routeId: 1,
      adventureId: 10,
      data: '2026-12-01',
      distanciaKm: 8,
      duracaoMin: 90,
    ));

    expect(server.adventures.single['estado'], 'concluida');
    api.dispose();
  });
}
