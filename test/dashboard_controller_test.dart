import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:trailmate/controllers/dashboard_controller.dart';
import 'package:trailmate/controllers/navigation_controller.dart';
import 'package:trailmate/services/api_client.dart';
import 'package:trailmate/services/dashboard_service.dart';

import 'helpers/dashboard_fixtures.dart';

http.Response _json(Object body, int status) => http.Response.bytes(
      utf8.encode(jsonEncode(body)),
      status,
      headers: {'content-type': 'application/json; charset=utf-8'},
    );

DashboardController _build(Future<http.Response> Function(http.Request) handler) {
  final api = ApiClient(baseUrl: 'http://test/api', httpClient: MockClient(handler))..setToken('tok');
  return DashboardController(DashboardService(api));
}

void main() {
  test('load: loading -> loaded com os dados da API (GET /dashboard com Bearer)', () async {
    String? auth;
    String? caminho;
    final c = _build((req) async {
      auth = req.headers['Authorization'];
      caminho = req.url.path;
      return _json(dashboardJson(), 200);
    });
    expect(c.status, DashboardStatus.loading);

    await c.load();
    expect(c.status, DashboardStatus.loaded);
    expect(c.data!.resumo.totalAtividades, 37);
    expect(c.error, isNull);
    expect(caminho, '/api/dashboard');
    expect(auth, 'Bearer tok');
  });

  test('primeira carga com erro -> status error e mensagem', () async {
    final c = _build((req) async => _json({'erro': 'Erro interno do servidor.'}, 500));
    await c.load();
    expect(c.status, DashboardStatus.error);
    expect(c.data, isNull);
    expect(c.error, 'Erro interno do servidor.');
  });

  test('atualizar com falha mantém os dados antigos e guarda o erro', () async {
    var falhar = false;
    final c = _build((req) async => falhar ? throw Exception('offline') : _json(dashboardJson(), 200));
    await c.load();

    falhar = true;
    await c.load();
    expect(c.status, DashboardStatus.loaded);
    expect(c.data, isNotNull);
    expect(c.error, contains('ligar ao servidor'));

    falhar = false;
    await c.load();
    expect(c.error, isNull);
  });

  test('pedidos repetidos enquanto há um em curso partilham o mesmo pedido', () async {
    var pedidos = 0;
    final c = _build((req) async {
      pedidos++;
      return _json(dashboardJson(), 200);
    });
    await Future.wait([c.load(), c.load(), c.load()]);
    expect(pedidos, 1);
    expect(c.isLoading, isFalse);
  });

  test('resposta com formato inválido -> erro tratado', () async {
    final c = _build((req) async => _json({'qualquer': 'coisa'}, 200));
    await c.load();
    expect(c.status, DashboardStatus.error);
    expect(c.error, 'Resposta inválida do servidor.');
  });

  test('NavigationController: seleção e secções visitadas', () {
    final nav = NavigationController();
    expect(nav.atual, AppTab.inicio);
    expect(nav.foiVisitada(AppTab.inicio), isTrue);
    expect(nav.foiVisitada(AppTab.agenda), isFalse);

    var avisos = 0;
    nav.addListener(() => avisos++);
    nav.select(AppTab.agenda);
    nav.select(AppTab.agenda); // repetido: não notifica
    expect(nav.atual, AppTab.agenda);
    expect(nav.foiVisitada(AppTab.agenda), isTrue);
    expect(avisos, 1);
  });
}
