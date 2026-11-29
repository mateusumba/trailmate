import 'package:flutter_test/flutter_test.dart';
import 'package:http/testing.dart';
import 'package:trailmate/models/adventure_input.dart';
import 'package:trailmate/models/enums.dart';
import 'package:trailmate/services/adventure_service.dart';
import 'package:trailmate/services/api_client.dart';
import 'package:trailmate/utils/formatters.dart';
import 'package:trailmate/utils/validators.dart';

import 'helpers/fake_server.dart';

({AdventureService service, FakeServer server}) _build(FakeServer server) => (
      service: AdventureService(
        ApiClient(baseUrl: 'http://test/api', httpClient: MockClient(server.handle))..setToken('tok'),
      ),
      server: server,
    );

Matcher _erro(ApiErrorType tipo) => throwsA(isA<ApiException>().having((e) => e.type, 'type', tipo));

void main() {
  group('AdventureInput', () {
    test('toJson usa exatamente os campos da API (data local sem fuso)', () {
      final input = AdventureInput(
        routeId: 2,
        dataHora: DateTime(2026, 12, 1, 9, 5),
        notas: '  Levar água  ',
        participantes: const [ParticipantInput(nome: 'Rita', email: ' rita@example.com '), ParticipantInput(nome: 'Pedro', email: '')],
      );
      expect(input.toJson(), {
        'route_id': 2,
        'data_hora': '2026-12-01T09:05:00',
        'notas': 'Levar água',
        'participantes': [
          {'nome': 'Rita', 'email': 'rita@example.com'},
          {'nome': 'Pedro'}, // email vazio não é enviado
        ],
      });
    });

    test('notas vazias vão como null', () {
      expect(AdventureInput(routeId: 1, dataHora: DateTime(2026, 1, 2, 3, 4), notas: '   ').toJson()['notas'], isNull);
    });
  });

  group('formatadores novos', () {
    test('formatApiDateTime e formatDateTimeFull', () {
      final d = DateTime(2026, 11, 27, 8, 0);
      expect(formatApiDateTime(d), '2026-11-27T08:00:00');
      expect(formatDateTimeFull(d), 'sex, 27 nov 2026 · 08:00');
    });

    test('formatDayHeader', () {
      final agora = DateTime(2026, 11, 21, 15);
      expect(formatDayHeader(DateTime(2026, 11, 21), now: agora), 'Hoje');
      expect(formatDayHeader(DateTime(2026, 11, 22), now: agora), 'Amanhã');
      expect(formatDayHeader(DateTime(2026, 11, 20), now: agora), 'Ontem');
      expect(formatDayHeader(DateTime(2026, 11, 27), now: agora), 'sex, 27 nov');
      expect(formatDayHeader(DateTime(2027, 1, 4), now: agora), 'seg, 4 jan 2027');
    });
  });

  group('validação de participantes', () {
    test('linha vazia é válida (é ignorada); email sem nome não', () {
      expect(Validators.participanteNome('', ''), isNull);
      expect(Validators.participanteNome('', 'a@b.pt'), isNotNull);
      expect(Validators.participanteNome('A', ''), isNotNull);
      expect(Validators.participanteNome('Rita', ''), isNull);
    });

    test('email opcional', () {
      expect(Validators.emailOpcional(''), isNull);
      expect(Validators.emailOpcional('rita@example.com'), isNull);
      expect(Validators.emailOpcional('rita'), isNotNull);
    });
  });

  group('AdventureService', () {
    final amanha = DateTime.now().add(const Duration(days: 1));

    test('list: só as do utilizador, com filtro de estado como query', () async {
      final t = _build(FakeServer(adventures: [
        fakeAdventure(1, 1, amanha),
        fakeAdventure(2, 2, amanha, estado: 'cancelada'),
        fakeAdventure(3, 1, amanha, userId: 2), // de outro utilizador: não vem
      ]));
      expect((await t.service.list()).map((a) => a.id), [1, 2]);
      expect((await t.service.list(estado: AdventureStatus.cancelada)).map((a) => a.id), [2]);
      expect(t.server.pedidosAventuras, ['', 'estado=cancelada']);
    });

    test('get: 200, 404 e 403 (aventura de outro utilizador)', () async {
      final t = _build(FakeServer(adventures: [fakeAdventure(1, 1, amanha), fakeAdventure(9, 1, amanha, userId: 2)]));
      expect((await t.service.get(1)).percurso.nome, 'Passadiços do Paiva');
      await expectLater(t.service.get(77), _erro(ApiErrorType.notFound));
      await expectLater(t.service.get(9), _erro(ApiErrorType.forbidden));
    });

    test('create envia POST com o corpo da API e devolve a aventura com participantes', () async {
      final t = _build(FakeServer());
      final criada = await t.service.create(AdventureInput(
        routeId: 2,
        dataHora: DateTime(2030, 5, 1, 9, 0),
        notas: 'Piquenique',
        participantes: const [ParticipantInput(nome: 'Rita Lopes', email: 'rita@example.com')],
      ));
      expect(t.server.escritasAventuras, ['POST /api/adventures']);
      expect(t.server.ultimoCorpoAventura!['route_id'], 2);
      expect(criada.estado, AdventureStatus.planeada);
      expect(criada.dataHora, DateTime(2030, 5, 1, 9, 0));
      expect(criada.participantes.single.nome, 'Rita Lopes');
      expect(criada.percurso.nome, 'Ecopista do Dão');
    });

    test('create com percurso inexistente -> 404; com dados inválidos -> 400 com campos', () async {
      final t = _build(FakeServer());
      await expectLater(
        t.service.create(AdventureInput(routeId: 999, dataHora: DateTime(2030, 1, 1, 9))),
        _erro(ApiErrorType.notFound),
      );
      try {
        await t.service.create(AdventureInput(
          routeId: 1,
          dataHora: DateTime(2030, 1, 1, 9),
          participantes: const [ParticipantInput(nome: 'X')],
        ));
        fail('devia lançar ApiException');
      } on ApiException catch (e) {
        expect(e.type, ApiErrorType.validation);
        expect(e.messageFor('participantes[0].nome'), contains('pelo menos 2'));
      }
    });

    test('update (PUT), setStatus (PATCH) e delete (DELETE)', () async {
      final t = _build(FakeServer(adventures: [fakeAdventure(1, 1, amanha)]));

      final editada = await t.service.update(1, AdventureInput(routeId: 3, dataHora: DateTime(2030, 6, 2, 10, 30), notas: 'Mudou'));
      expect(editada.routeId, 3);
      expect(editada.notas, 'Mudou');
      expect(editada.participantes, isEmpty);

      final cancelada = await t.service.setStatus(1, AdventureStatus.cancelada);
      expect(cancelada.estado, AdventureStatus.cancelada);
      expect(t.server.ultimoCorpoAventura, {'estado': 'cancelada'});

      await t.service.delete(1);
      expect(t.server.adventures, isEmpty);
      expect(t.server.escritasAventuras, ['PUT /api/adventures/1', 'PATCH /api/adventures/1/estado', 'DELETE /api/adventures/1']);
    });

    test('resposta com formato inválido -> invalidResponse', () async {
      final api = ApiClient(baseUrl: 'http://test/api', httpClient: MockClient((_) async => jsonResponse({'a': 1}, 200)));
      await expectLater(AdventureService(api).list(), _erro(ApiErrorType.invalidResponse));
    });
  });
}
