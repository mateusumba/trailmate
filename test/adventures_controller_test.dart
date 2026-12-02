import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/testing.dart';
import 'package:trailmate/controllers/adventure_detail_controller.dart';
import 'package:trailmate/controllers/adventure_form_controller.dart';
import 'package:trailmate/controllers/adventures_controller.dart';
import 'package:trailmate/controllers/load_status.dart';
import 'package:trailmate/models/adventure.dart';
import 'package:trailmate/models/adventure_input.dart';
import 'package:trailmate/models/enums.dart';
import 'package:trailmate/services/adventure_service.dart';
import 'package:trailmate/services/api_client.dart';
import 'package:trailmate/services/trail_service.dart';

import 'helpers/fake_server.dart';

ApiClient _api(FakeServer s) => ApiClient(baseUrl: 'http://test/api', httpClient: MockClient(s.handle))..setToken('tok');

DateTime _dia(int dias, [int h = 9, int m = 0]) {
  final n = DateTime.now();
  return DateTime(n.year, n.month, n.day + dias, h, m);
}

FakeServer _servidor() => FakeServer(adventures: [
      fakeAdventure(1, 1, _dia(1), notas: 'Levar água', participantes: [
        {'id': 1, 'nome': 'Ana Ferreira', 'email': 'ana@trailmate.pt'},
      ]),
      fakeAdventure(2, 2, _dia(5, 8)),
      fakeAdventure(3, 3, _dia(-20), estado: 'concluida'),
      fakeAdventure(4, 4, _dia(3), estado: 'cancelada'),
      fakeAdventure(9, 1, _dia(2), userId: 2),
    ]);

AdventuresController _agenda(FakeServer s, {VoidCallback? onChanged}) =>
    AdventuresController(AdventureService(_api(s)), onChanged: onChanged);

typedef VoidCallback = void Function();

void main() {
  group('AdventuresController', () {
    test('load: por omissão mostra as planeadas, ordenadas por data', () async {
      final s = _servidor();
      final c = _agenda(s);
      expect(c.status, LoadStatus.loading);
      await c.load();
      expect(c.status, LoadStatus.loaded);
      expect(c.filtro, AgendaFilter.planeadas);
      expect(c.adventures.map((a) => a.id), [1, 2]);
      expect(s.pedidosAventuras.single, 'estado=planeada');
    });

    test('setFilter pede ao servidor com o estado escolhido', () async {
      final s = _servidor();
      final c = _agenda(s);
      await c.load();

      await c.setFilter(AgendaFilter.todas);
      expect(c.adventures.map((a) => a.id), [3, 1, 4, 2]); // por data
      await c.setFilter(AgendaFilter.concluidas);
      expect(c.adventures.map((a) => a.id), [3]);
      await c.setFilter(AgendaFilter.canceladas);
      expect(c.adventures.map((a) => a.id), [4]);
      expect(s.pedidosAventuras, ['estado=planeada', '', 'estado=concluida', 'estado=cancelada']);

      await c.setFilter(AgendaFilter.canceladas); // igual: não repete o pedido
      expect(s.pedidosAventuras, hasLength(4));
    });

    test('ensureLoaded só carrega uma vez', () async {
      final s = _servidor();
      final c = _agenda(s);
      await Future.wait([c.ensureLoaded(), c.ensureLoaded()]);
      await c.ensureLoaded();
      expect(s.pedidosAventuras, hasLength(1));
    });

    test('erro da API -> status error; depois recupera', () async {
      final s = _servidor()..falharAventuras = true;
      final c = _agenda(s);
      await c.load();
      expect(c.status, LoadStatus.error);
      expect(c.error, 'Erro interno do servidor.');
      s.falharAventuras = false;
      await c.load();
      expect(c.status, LoadStatus.loaded);
    });

    test('create: grava na API, entra na lista ordenada e avisa onChanged', () async {
      final s = _servidor();
      var avisos = 0;
      final c = _agenda(s, onChanged: () => avisos++);
      await c.load();

      final r = await c.create(AdventureInput(routeId: 4, dataHora: _dia(2, 7, 30), notas: 'Nova'));
      expect(r.ok, isTrue);
      expect(r.adventure!.id, greaterThan(99));
      expect(c.adventures.map((a) => a.id), [1, r.adventure!.id, 2]); // amanhã, depois de amanhã, +5 dias
      expect(s.adventures.any((a) => a['notas'] == 'Nova'), isTrue); // persistido no "servidor"
      expect(avisos, 1);
    });

    test('create com erro da API devolve a exceção e não altera a lista', () async {
      final s = _servidor()..falharEscritaAventuras = true;
      var avisos = 0;
      final c = _agenda(s, onChanged: () => avisos++);
      await c.load();

      final r = await c.create(AdventureInput(routeId: 1, dataHora: _dia(2)));
      expect(r.ok, isFalse);
      expect(r.error, 'Erro interno do servidor.');
      expect(c.adventures.map((a) => a.id), [1, 2]);
      expect(avisos, 0);
    });

    test('update substitui a aventura e os participantes', () async {
      final s = _servidor();
      final c = _agenda(s);
      await c.load();

      final r = await c.update(
        1,
        AdventureInput(routeId: 2, dataHora: _dia(10), notas: 'Editada', participantes: const [ParticipantInput(nome: 'Rui Costa')]),
      );
      expect(r.ok, isTrue);
      expect(c.adventures.map((a) => a.id), [2, 1]); // passou para depois da aventura 2
      expect(c.adventures.last.notas, 'Editada');
      expect(c.adventures.last.participantes.single.nome, 'Rui Costa');
    });

    test('setStatus: ao cancelar sai da lista "Planeadas"; reativar noutro filtro', () async {
      final s = _servidor();
      final c = _agenda(s);
      await c.load();

      final r = await c.setStatus(1, AdventureStatus.cancelada);
      expect(r.adventure!.estado, AdventureStatus.cancelada);
      expect(c.adventures.map((a) => a.id), [2]);
      expect(s.adventures.firstWhere((a) => a['id'] == 1)['estado'], 'cancelada');
    });

    test('remove: elimina na API e retira da lista; erro mantém', () async {
      final s = _servidor();
      final c = _agenda(s);
      await c.load();

      s.falharEscritaAventuras = true;
      expect((await c.remove(1)).ok, isFalse);
      expect(c.adventures.map((a) => a.id), [1, 2]);

      s.falharEscritaAventuras = false;
      expect((await c.remove(1)).ok, isTrue);
      expect(c.adventures.map((a) => a.id), [2]);
      expect(s.adventures.any((a) => a['id'] == 1), isFalse);
    });

    test('permissões: aventura de outro utilizador -> 403 e nada muda', () async {
      final s = _servidor();
      final c = _agenda(s);
      await c.load();
      final r = await c.remove(9);
      expect(r.ok, isFalse);
      expect(r.exception!.type, ApiErrorType.forbidden);
      expect(s.adventures.any((a) => a['id'] == 9), isTrue);
    });

    test('resposta atrasada de um filtro antigo é ignorada', () async {
      final s = _servidor();
      final porta = Completer<void>();
      final c = _agenda(s);
      await c.load();

      s.portaAventuras = porta; // o próximo pedido (Todas) fica pendente
      final lento = c.setFilter(AgendaFilter.todas);
      await c.setFilter(AgendaFilter.concluidas); // rápido
      expect(c.adventures.map((a) => a.id), [3]);

      porta.complete();
      await lento;
      expect(c.adventures.map((a) => a.id), [3]); // não foi substituída
    });
  });

  group('AdventureDetailController', () {
    Adventure inicial(FakeServer s) =>
        Adventure.fromJson(s.aventuraJson(1));

    test('refresh atualiza com os dados do servidor', () async {
      final s = _servidor();
      final agenda = _agenda(s);
      final d = AdventureDetailController(AdventureService(_api(s)), agenda, inicial(s));
      s.adventures.first['notas'] = 'Alterada noutro sítio';
      await d.refresh();
      expect(d.adventure.notas, 'Alterada noutro sítio');
      expect(d.error, isNull);
    });

    test('404 e 403 dão mensagens claras e mantêm os dados', () async {
      final s = _servidor();
      final agenda = _agenda(s);
      final d = AdventureDetailController(AdventureService(_api(s)), agenda, inicial(s));
      s.adventures.removeWhere((a) => a['id'] == 1);
      await d.refresh();
      expect(d.error, 'Esta aventura já não existe.');
      expect(d.adventure.id, 1);

      final proibida = AdventureDetailController(
        AdventureService(_api(s)),
        agenda,
        Adventure.fromJson(s.aventuraJson(9)),
      );
      await proibida.refresh();
      expect(proibida.error, 'Não tens permissão para aceder a esta aventura.');
    });

    test('setStatus atualiza a aventura mostrada e a agenda partilhada', () async {
      final s = _servidor();
      final agenda = _agenda(s);
      await agenda.load();
      final d = AdventureDetailController(AdventureService(_api(s)), agenda, inicial(s));

      final r = await d.setStatus(AdventureStatus.cancelada);
      expect(r.ok, isTrue);
      expect(d.adventure.estado, AdventureStatus.cancelada);
      expect(d.busy, isFalse);
      expect(agenda.adventures.map((a) => a.id), [2]);
    });

    test('remove elimina; com erro devolve a mensagem', () async {
      final s = _servidor();
      final agenda = _agenda(s);
      await agenda.load();
      final d = AdventureDetailController(AdventureService(_api(s)), agenda, inicial(s));

      s.falharEscritaAventuras = true;
      expect((await d.remove()).error, 'Erro interno do servidor.');
      s.falharEscritaAventuras = false;
      expect((await d.remove()).ok, isTrue);
      expect(s.adventures.any((a) => a['id'] == 1), isFalse);
    });
  });

  group('AdventureFormController', () {
    AdventureFormController form(FakeServer s, {Adventure? editing}) => AdventureFormController(
          TrailService(_api(s)),
          _agenda(s),
          editing: editing,
        );

    test('loadTrails carrega os percursos para o seletor; erro permite repetir', () async {
      final s = FakeServer()..falharPercursos = true;
      final f = form(s);
      await f.loadTrails();
      expect(f.trailsStatus, LoadStatus.error);
      expect(f.trailsError, 'Erro interno do servidor.');

      s.falharPercursos = false;
      await f.loadTrails();
      expect(f.trailsStatus, LoadStatus.loaded);
      expect(f.trails, hasLength(4));
    });

    test('submit cria a aventura; erros 400 ficam por campo e clearError limpa', () async {
      final s = FakeServer();
      final f = form(s);

      final mau = await f.submit(AdventureInput(
        routeId: 1,
        dataHora: _dia(1),
        participantes: const [ParticipantInput(nome: 'Rita', email: 'sem-arroba')],
      ));
      expect(mau.ok, isFalse);
      expect(f.error, 'Dados inválidos.');
      expect(f.fieldError('participantes[0].email'), 'O email não é válido.');
      expect(f.saving, isFalse);
      f.clearError();
      expect(f.error, isNull);
      expect(f.fieldError('participantes[0].email'), isNull);

      final bom = await f.submit(AdventureInput(routeId: 1, dataHora: _dia(1)));
      expect(bom.ok, isTrue);
      expect(s.adventures, hasLength(1));
    });

    test('submit em modo edição faz PUT na aventura existente', () async {
      final s = _servidor();
      final existente = Adventure.fromJson(s.aventuraJson(2));
      final f = form(s, editing: existente);

      final r = await f.submit(AdventureInput(routeId: 2, dataHora: _dia(8), notas: 'Atualizada'));
      expect(r.ok, isTrue);
      expect(s.escritasAventuras.last, 'PUT /api/adventures/2');
      expect(s.adventures.firstWhere((a) => a['id'] == 2)['notas'], 'Atualizada');
    });

    test('percurso inexistente -> mensagem do servidor', () async {
      final f = form(FakeServer());
      final r = await f.submit(AdventureInput(routeId: 999, dataHora: _dia(1)));
      expect(r.ok, isFalse);
      expect(f.error, 'Percurso não encontrado.');
    });
  });
}
