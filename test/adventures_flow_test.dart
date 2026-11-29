import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/testing.dart';
import 'package:trailmate/main.dart';
import 'package:trailmate/services/api_client.dart';
import 'package:trailmate/services/token_storage.dart';
import 'package:trailmate/utils/formatters.dart';
import 'package:trailmate/views/adventures/adventure_detail_view.dart';
import 'package:trailmate/views/adventures/adventure_form_view.dart';
import 'package:trailmate/views/adventures/agenda_view.dart';
import 'package:trailmate/views/dashboard/dashboard_view.dart';
import 'package:trailmate/views/trails/explore_view.dart';
import 'package:trailmate/views/trails/trail_detail_view.dart';

import 'helpers/fake_picker.dart';
import 'helpers/fake_server.dart';

DateTime _dia(int dias, [int h = 9, int m = 0]) {
  final n = DateTime.now();
  return DateTime(n.year, n.month, n.day + dias, h, m);
}

/// A1 amanhã (percurso 1, 2 participantes) · A2 daqui a 5 dias (percurso 2) · A3 concluída (percurso 3)
/// A4 cancelada (percurso 4) · A9 de OUTRO utilizador.
FakeServer _servidor() => FakeServer(adventures: [
      fakeAdventure(1, 1, _dia(1), notas: 'Levar água', participantes: [
        {'id': 1, 'nome': 'Ana Ferreira', 'email': 'ana@trailmate.pt'},
        {'id': 2, 'nome': 'Rui Costa', 'email': null},
      ]),
      fakeAdventure(2, 2, _dia(5, 8)),
      fakeAdventure(3, 3, _dia(-20), estado: 'concluida'),
      fakeAdventure(4, 4, _dia(3), estado: 'cancelada'),
      fakeAdventure(9, 1, _dia(2), userId: 2),
    ]);

Future<void> _abrir(
  WidgetTester tester,
  FakeServer server, {
  FakeDateTimePicker? picker,
  MemoryTokenStorage? storage,
}) async {
  tester.view.physicalSize = const Size(1600, 2600);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);

  await tester.pumpWidget(TrailMateApp(
    apiClient: ApiClient(baseUrl: 'http://test/api', httpClient: MockClient(server.handle)),
    tokenStorage: storage ?? MemoryTokenStorage('guardado'),
    dateTimePicker: picker ?? FakeDateTimePicker(),
  ));
  await tester.pumpAndSettle();
}

Finder _naBarra(String texto) => find.descendant(of: find.byType(NavigationBar), matching: find.text(texto));

Future<void> _irPara(WidgetTester tester, String separador) async {
  await tester.tap(_naBarra(separador));
  await tester.pumpAndSettle();
}

Finder _emAgenda(Finder f) => find.descendant(of: find.byType(AgendaView), matching: f);
Finder _emDetalhe(Finder f) => find.descendant(of: find.byType(AdventureDetailView), matching: f);
Finder _emForm(Finder f) => find.descendant(of: find.byType(AdventureFormView), matching: f);
Finder _emDash(Finder f) => find.descendant(of: find.byType(DashboardView), matching: f);

Future<void> _toque(WidgetTester tester, Finder f) async {
  await tester.tap(f);
  await tester.pumpAndSettle();
}

Future<void> _escolherPercurso(WidgetTester tester, String nome) async {
  await _toque(tester, find.byKey(const Key('route_dropdown')));
  await _toque(tester, find.text(nome).last);
}

Future<void> _escolherData(WidgetTester tester, FakeDateTimePicker picker, DateTime quando) async {
  picker.resposta = quando;
  await _toque(tester, find.byKey(const Key('adv_date_field')));
}

Future<void> _abrirDetalheDaAgenda(WidgetTester tester, String nomePercurso) async {
  await _irPara(tester, 'Agenda');
  await _toque(tester, _emAgenda(find.text(nomePercurso)));
}

void main() {
  group('Agenda', () {
    testWidgets('lista as aventuras planeadas do utilizador, agrupadas por dia', (tester) async {
      final s = _servidor();
      await _abrir(tester, s);
      await _irPara(tester, 'Agenda');

      expect(_emAgenda(find.text('Passadiços do Paiva')), findsOneWidget); // A1
      expect(_emAgenda(find.text('Ecopista do Dão')), findsOneWidget); // A2
      expect(_emAgenda(find.text('Trail Manteigas – Torre')), findsNothing); // concluída
      expect(_emAgenda(find.text('Passeio Ribeirinho Belém')), findsNothing); // cancelada
      expect(_emAgenda(find.text('Amanhã')), findsOneWidget); // cabeçalho do dia
      expect(_emAgenda(find.text('2 participantes')), findsOneWidget);
      expect(_emAgenda(find.text('Arouca')), findsOneWidget);
      expect(s.pedidosAventuras.last, 'estado=planeada');
    });

    testWidgets('filtros por estado pedem ao servidor', (tester) async {
      final s = _servidor();
      await _abrir(tester, s);
      await _irPara(tester, 'Agenda');

      await _toque(tester, find.widgetWithText(FilterChip, 'Todas'));
      expect(s.pedidosAventuras.last, '');
      for (final nome in ['Passadiços do Paiva', 'Ecopista do Dão', 'Trail Manteigas – Torre', 'Passeio Ribeirinho Belém']) {
        expect(_emAgenda(find.text(nome)), findsOneWidget);
      }

      await _toque(tester, find.widgetWithText(FilterChip, 'Concluídas'));
      expect(_emAgenda(find.text('Trail Manteigas – Torre')), findsOneWidget);
      expect(_emAgenda(find.text('Passadiços do Paiva')), findsNothing);

      await _toque(tester, find.widgetWithText(FilterChip, 'Canceladas'));
      expect(s.pedidosAventuras.last, 'estado=cancelada');
      expect(_emAgenda(find.text('Passeio Ribeirinho Belém')), findsOneWidget);
    });

    testWidgets('mostra o estado de carregamento', (tester) async {
      final s = _servidor();
      await _abrir(tester, s);
      s.portaAventuras = Completer<void>();
      final porta = s.portaAventuras!;

      await tester.tap(_naBarra('Agenda'));
      await tester.pump();
      await tester.pump();
      await tester.pump();
      expect(find.text('A carregar aventuras…'), findsOneWidget);

      porta.complete();
      await tester.pumpAndSettle();
      expect(_emAgenda(find.text('Passadiços do Paiva')), findsOneWidget);
    });

    testWidgets('estados vazios por filtro, com atalho para planear', (tester) async {
      await _abrir(tester, FakeServer());
      await _irPara(tester, 'Agenda');

      expect(_emAgenda(find.text('Sem aventuras planeadas')), findsOneWidget);
      expect(find.byKey(const Key('empty_new_adventure')), findsOneWidget);

      await _toque(tester, find.widgetWithText(FilterChip, 'Concluídas'));
      expect(_emAgenda(find.text('Sem aventuras concluídas')), findsOneWidget);
    });

    testWidgets('erro da API mostra mensagem e "Tentar de novo" recupera', (tester) async {
      final s = _servidor()..falharAventuras = true;
      await _abrir(tester, s);
      await _irPara(tester, 'Agenda');
      expect(_emAgenda(find.text('Erro interno do servidor.')), findsOneWidget);

      s.falharAventuras = false;
      await _toque(tester, _emAgenda(find.text('Tentar de novo')));
      expect(_emAgenda(find.text('Passadiços do Paiva')), findsOneWidget);
    });

    testWidgets('401 ao carregar a agenda termina a sessão', (tester) async {
      final s = _servidor()..aventurasNaoAutorizado = true;
      final storage = MemoryTokenStorage('guardado');
      await _abrir(tester, s, storage: storage);
      await _irPara(tester, 'Agenda');

      expect(find.text('Bem-vindo de volta'), findsOneWidget);
      expect(find.byType(NavigationBar), findsNothing);
      expect(storage.token, isNull);
    });

    testWidgets('botão Atualizar volta a pedir a agenda', (tester) async {
      final s = _servidor();
      await _abrir(tester, s);
      await _irPara(tester, 'Agenda');
      final antes = s.pedidosAventuras.length;

      await _toque(tester, find.byTooltip('Atualizar agenda'));
      expect(s.pedidosAventuras.length, antes + 1);
    });
  });

  group('Detalhe da aventura', () {
    testWidgets('mostra percurso, data, estado, organizador, notas e participantes', (tester) async {
      final s = _servidor();
      await _abrir(tester, s);
      await _abrirDetalheDaAgenda(tester, 'Passadiços do Paiva');

      expect(find.byType(AdventureDetailView), findsOneWidget);
      expect(_emDetalhe(find.text('Passadiços do Paiva')), findsOneWidget);
      expect(_emDetalhe(find.text('Arouca')), findsOneWidget);
      expect(_emDetalhe(find.text(formatDateTimeFull(_dia(1)))), findsOneWidget);
      expect(_emDetalhe(find.text('Organizada por Ana Ferreira')), findsOneWidget);
      expect(_emDetalhe(find.text('Planeada')), findsOneWidget);
      expect(_emDetalhe(find.text('8,7 km')), findsOneWidget);
      expect(_emDetalhe(find.text('3 h')), findsOneWidget);
      expect(_emDetalhe(find.text('Levar água')), findsOneWidget);
      expect(_emDetalhe(find.text('Participantes (2)')), findsOneWidget);
      expect(_emDetalhe(find.text('Rui Costa')), findsOneWidget);
      expect(_emDetalhe(find.text('ana@trailmate.pt')), findsOneWidget);
      expect(find.byKey(const Key('adv_cancel')), findsOneWidget);
      expect(s.pedidosDetalheAventura, 1); // GET /adventures/:id
    });

    testWidgets('cancelar pede confirmação e só depois chama a API', (tester) async {
      final s = _servidor();
      await _abrir(tester, s);
      await _abrirDetalheDaAgenda(tester, 'Passadiços do Paiva');

      await _toque(tester, find.byKey(const Key('adv_cancel')));
      expect(find.text('Cancelar aventura?'), findsOneWidget);
      await _toque(tester, find.text('Voltar'));
      expect(s.escritasAventuras, isEmpty); // nada foi alterado

      await _toque(tester, find.byKey(const Key('adv_cancel')));
      await _toque(tester, find.widgetWithText(FilledButton, 'Cancelar aventura'));

      expect(s.escritasAventuras, ['PATCH /api/adventures/1/estado']);
      expect(s.ultimoCorpoAventura, {'estado': 'cancelada'});
      expect(_emDetalhe(find.text('Cancelada')), findsOneWidget);
      expect(find.byKey(const Key('adv_reactivate')), findsOneWidget);
      expect(find.byKey(const Key('adv_cancel')), findsNothing);
      expect(find.text('Aventura cancelada'), findsWidgets);

      await _toque(tester, find.byType(BackButton)); // a agenda (filtro "Planeadas") já não a mostra
      expect(_emAgenda(find.text('Passadiços do Paiva')), findsNothing);
      expect(_emAgenda(find.text('Ecopista do Dão')), findsOneWidget);
    });

    testWidgets('reativar uma aventura cancelada', (tester) async {
      final s = _servidor();
      await _abrir(tester, s);
      await _irPara(tester, 'Agenda');
      await _toque(tester, find.widgetWithText(FilterChip, 'Canceladas'));
      await _toque(tester, _emAgenda(find.text('Passeio Ribeirinho Belém')));

      await _toque(tester, find.byKey(const Key('adv_reactivate')));
      expect(s.ultimoCorpoAventura, {'estado': 'planeada'});
      expect(_emDetalhe(find.text('Planeada')), findsOneWidget);
      expect(find.text('Aventura reativada'), findsWidgets);
    });

    testWidgets('eliminar pede confirmação, apaga na API e volta à agenda', (tester) async {
      final s = _servidor();
      await _abrir(tester, s);
      await _abrirDetalheDaAgenda(tester, 'Ecopista do Dão');

      await _toque(tester, find.byKey(const Key('adv_delete')));
      expect(find.text('Eliminar aventura?'), findsOneWidget);
      await _toque(tester, find.text('Voltar'));
      expect(s.escritasAventuras, isEmpty);

      await _toque(tester, find.byKey(const Key('adv_delete')));
      await _toque(tester, find.widgetWithText(FilledButton, 'Eliminar'));

      expect(s.escritasAventuras, ['DELETE /api/adventures/2']);
      expect(s.adventures.any((a) => a['id'] == 2), isFalse);
      expect(find.byType(AdventureDetailView), findsNothing);
      expect(_emAgenda(find.text('Ecopista do Dão')), findsNothing);
      expect(find.text('Aventura eliminada'), findsWidgets);
      expect(s.pedidosDashboard, 2); // o Início foi atualizado
    });

    testWidgets('erro ao eliminar mostra a mensagem e mantém o ecrã', (tester) async {
      final s = _servidor();
      await _abrir(tester, s);
      await _abrirDetalheDaAgenda(tester, 'Ecopista do Dão');
      s.falharEscritaAventuras = true;

      await _toque(tester, find.byKey(const Key('adv_delete')));
      await _toque(tester, find.widgetWithText(FilledButton, 'Eliminar'));

      expect(find.byType(AdventureDetailView), findsOneWidget);
      expect(find.text('Erro interno do servidor.'), findsWidgets);
      expect(s.adventures.any((a) => a['id'] == 2), isTrue);
    });
  });

  group('Criar aventura', () {
    testWidgets('valida os campos obrigatórios antes de chamar a API', (tester) async {
      final s = _servidor();
      await _abrir(tester, s);
      await _irPara(tester, 'Agenda');
      await _toque(tester, find.byKey(const Key('new_adventure')));

      expect(find.byType(AdventureFormView), findsOneWidget);
      expect(_emForm(find.text('Nova aventura')), findsOneWidget);

      await _toque(tester, find.byKey(const Key('adv_save')));
      expect(_emForm(find.text('Escolhe um percurso.')), findsOneWidget);
      expect(_emForm(find.text('Escolhe a data e a hora.')), findsOneWidget);
      expect(s.escritasAventuras, isEmpty);
    });

    testWidgets('cria a aventura com percurso, data, notas e participantes', (tester) async {
      final s = _servidor();
      final picker = FakeDateTimePicker();
      await _abrir(tester, s, picker: picker);
      await _irPara(tester, 'Agenda');
      await _toque(tester, find.byKey(const Key('new_adventure')));

      await _escolherPercurso(tester, 'Ecopista do Dão');
      final quando = _dia(2, 10);
      await _escolherData(tester, picker, quando);
      expect(_emForm(find.text(formatDateTimeFull(quando))), findsOneWidget);

      await tester.enterText(find.byKey(const Key('adv_notas')), 'Piquenique no parque');
      await _toque(tester, find.byKey(const Key('adv_add_participant')));
      await tester.enterText(find.byKey(const Key('adv_p0_nome')), 'Rita Lopes');
      await tester.enterText(find.byKey(const Key('adv_p0_email')), 'rita@example.com');
      await _toque(tester, find.byKey(const Key('adv_save')));

      // pedido real à API com os campos que o backend aceita
      expect(s.escritasAventuras, ['POST /api/adventures']);
      expect(s.ultimoCorpoAventura, {
        'route_id': 2,
        'data_hora': formatApiDateTime(quando),
        'notas': 'Piquenique no parque',
        'participantes': [
          {'nome': 'Rita Lopes', 'email': 'rita@example.com'},
        ],
      });
      final criada = s.adventures.last;
      expect((criada['participantes'] as List).single['nome'], 'Rita Lopes'); // guardados com a aventura

      // voltou à Agenda, que já mostra a nova aventura (2 do percurso "Ecopista do Dão": A2 e a nova)
      expect(find.byType(AdventureFormView), findsNothing);
      expect(_emAgenda(find.text('Ecopista do Dão')), findsNWidgets(2));
      expect(find.text('Aventura criada'), findsWidgets);
      expect(s.pedidosDashboard, 2); // o Início voltou a pedir os dados
    });

    testWidgets('não aceita data no passado', (tester) async {
      final s = _servidor();
      final picker = FakeDateTimePicker();
      await _abrir(tester, s, picker: picker);
      await _irPara(tester, 'Agenda');
      await _toque(tester, find.byKey(const Key('new_adventure')));

      await _escolherPercurso(tester, 'Ecopista do Dão');
      await _escolherData(tester, picker, _dia(-1));
      await _toque(tester, find.byKey(const Key('adv_save')));

      expect(_emForm(find.text('A data e a hora têm de ser no futuro.')), findsOneWidget);
      expect(s.escritasAventuras, isEmpty);
    });

    testWidgets('valida participantes e permite removê-los', (tester) async {
      final s = _servidor();
      final picker = FakeDateTimePicker();
      await _abrir(tester, s, picker: picker);
      await _irPara(tester, 'Agenda');
      await _toque(tester, find.byKey(const Key('new_adventure')));
      await _escolherPercurso(tester, 'Ecopista do Dão');
      await _escolherData(tester, picker, _dia(2, 10));

      await _toque(tester, find.byKey(const Key('adv_add_participant')));
      await tester.enterText(find.byKey(const Key('adv_p0_email')), 'invalido');
      await _toque(tester, find.byKey(const Key('adv_save')));
      expect(_emForm(find.text('Indica o nome do participante.')), findsOneWidget);
      expect(_emForm(find.text('Indica um email válido.')), findsOneWidget);
      expect(s.escritasAventuras, isEmpty);

      await _toque(tester, find.byKey(const Key('adv_remove_p0')));
      expect(find.byKey(const Key('adv_p0_nome')), findsNothing);
      await _toque(tester, find.byKey(const Key('adv_save')));
      expect(s.ultimoCorpoAventura!['participantes'], isEmpty);
    });

    testWidgets('erro da API ao guardar fica visível no formulário e permite repetir', (tester) async {
      final s = _servidor()..falharEscritaAventuras = true;
      final picker = FakeDateTimePicker();
      await _abrir(tester, s, picker: picker);
      await _irPara(tester, 'Agenda');
      await _toque(tester, find.byKey(const Key('new_adventure')));
      await _escolherPercurso(tester, 'Ecopista do Dão');
      await _escolherData(tester, picker, _dia(2, 10));

      await _toque(tester, find.byKey(const Key('adv_save')));
      expect(_emForm(find.text('Erro interno do servidor.')), findsOneWidget);
      expect(find.byType(AdventureFormView), findsOneWidget);

      s.falharEscritaAventuras = false;
      await _toque(tester, find.byKey(const Key('adv_save')));
      expect(find.byType(AdventureFormView), findsNothing);
      expect(s.adventures.where((a) => a['route_id'] == 2), hasLength(2));
    });

    testWidgets('a partir do detalhe de um percurso o percurso já vem escolhido', (tester) async {
      final s = FakeServer();
      final picker = FakeDateTimePicker();
      await _abrir(tester, s, picker: picker);
      await _irPara(tester, 'Explorar');
      await _toque(tester, find.descendant(of: find.byType(ExploreView), matching: find.text('Ecopista do Dão')));

      await _toque(tester, find.byKey(const Key('detail_plan_button')));
      expect(find.byType(AdventureFormView), findsOneWidget);
      expect(
        find.descendant(of: find.byKey(const Key('route_dropdown')), matching: find.text('Ecopista do Dão')),
        findsWidgets,
      );

      await _escolherData(tester, picker, _dia(4, 8));
      await _toque(tester, find.byKey(const Key('adv_save')));

      expect(s.adventures.single['route_id'], 2);
      expect(find.byType(AdventureFormView), findsNothing);
      expect(find.byType(TrailDetailView), findsOneWidget); // voltou ao percurso
      expect(find.text('Aventura criada'), findsWidgets);

      await _toque(tester, find.byType(BackButton));
      await _irPara(tester, 'Agenda');
      expect(_emAgenda(find.text('Ecopista do Dão')), findsOneWidget); // a agenda já a inclui
    });

    testWidgets('o atalho do estado vazio abre o formulário', (tester) async {
      await _abrir(tester, FakeServer());
      await _irPara(tester, 'Agenda');
      await _toque(tester, find.byKey(const Key('empty_new_adventure')));
      expect(find.byType(AdventureFormView), findsOneWidget);
    });
  });

  group('Editar aventura', () {
    testWidgets('abre preenchida, altera notas, data e participantes e atualiza o detalhe', (tester) async {
      final s = _servidor();
      final picker = FakeDateTimePicker();
      await _abrir(tester, s, picker: picker);
      await _abrirDetalheDaAgenda(tester, 'Passadiços do Paiva');

      await _toque(tester, find.byKey(const Key('adv_edit')));
      expect(_emForm(find.text('Editar aventura')), findsOneWidget);
      expect(tester.widget<TextFormField>(find.byKey(const Key('adv_notas'))).controller!.text, 'Levar água');
      expect(tester.widget<TextFormField>(find.byKey(const Key('adv_p0_nome'))).controller!.text, 'Ana Ferreira');
      expect(tester.widget<TextFormField>(find.byKey(const Key('adv_p1_nome'))).controller!.text, 'Rui Costa');
      expect(
        find.descendant(of: find.byKey(const Key('route_dropdown')), matching: find.text('Passadiços do Paiva')),
        findsWidgets,
      );

      await tester.enterText(find.byKey(const Key('adv_notas')), 'Notas novas');
      await _toque(tester, find.byKey(const Key('adv_remove_p1')));
      await _toque(tester, find.byKey(const Key('adv_add_participant')));
      await tester.enterText(find.byKey(const Key('adv_p1_nome')), 'Marta Silva');
      final novaData = _dia(3, 7, 45);
      await _escolherData(tester, picker, novaData);
      await _toque(tester, find.byKey(const Key('adv_save')));

      expect(s.escritasAventuras, ['PUT /api/adventures/1']);
      final enviados = (s.ultimoCorpoAventura!['participantes'] as List).map((p) => (p as Map)['nome']).toList();
      expect(enviados, ['Ana Ferreira', 'Marta Silva']);

      // voltou ao detalhe, já com os dados novos
      expect(find.byType(AdventureFormView), findsNothing);
      expect(_emDetalhe(find.text('Notas novas')), findsOneWidget);
      expect(_emDetalhe(find.text('Participantes (2)')), findsOneWidget);
      expect(_emDetalhe(find.text('Marta Silva')), findsOneWidget);
      expect(_emDetalhe(find.text('Rui Costa')), findsNothing);
      expect(_emDetalhe(find.text(formatDateTimeFull(novaData))), findsOneWidget);
      expect(find.text('Aventura atualizada'), findsWidgets);

      await _toque(tester, find.byType(BackButton)); // a agenda reflete a alteração
      expect(_emAgenda(find.text('Passadiços do Paiva')), findsOneWidget);
    });
  });

  group('Integração com o Início', () {
    testWidgets('o Início mostra as próximas aventuras reais e o cartão abre o detalhe sem pedir a agenda', (tester) async {
      final s = _servidor();
      await _abrir(tester, s);

      expect(_emDash(find.text('Passadiços do Paiva')), findsOneWidget);
      expect(_emDash(find.text('Ecopista do Dão')), findsOneWidget);
      expect(_emDash(find.text('Passeio Ribeirinho Belém')), findsNothing); // cancelada: não é "próxima"

      await _toque(tester, _emDash(find.text('Passadiços do Paiva')));
      expect(find.byType(AdventureDetailView), findsOneWidget);
      expect(_emDetalhe(find.text('Participantes (2)')), findsOneWidget);
      expect(s.pedidosAventuras, isEmpty); // não pediu a lista inteira sem necessidade
    });

    testWidgets('cancelar a partir do Início atualiza a secção "Próximas aventuras"', (tester) async {
      final s = _servidor();
      await _abrir(tester, s);
      await _toque(tester, _emDash(find.text('Passadiços do Paiva')));

      await _toque(tester, find.byKey(const Key('adv_cancel')));
      await _toque(tester, find.widgetWithText(FilledButton, 'Cancelar aventura'));
      await _toque(tester, find.byType(BackButton));

      expect(_emDash(find.text('Passadiços do Paiva')), findsNothing);
      expect(_emDash(find.text('Ecopista do Dão')), findsOneWidget);
      expect(s.pedidosDashboard, 2); // um único pedido extra
    });
  });
}
