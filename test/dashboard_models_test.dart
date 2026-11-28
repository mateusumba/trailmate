import 'package:flutter_test/flutter_test.dart';
import 'package:trailmate/models/dashboard.dart';
import 'package:trailmate/models/enums.dart';
import 'package:trailmate/models/user.dart';

import 'helpers/dashboard_fixtures.dart';

void main() {
  test('DashboardData.fromJson lê o formato real da API (inclui números inteiros)', () {
    final d = DashboardData.fromJson(dashboardJson());

    expect(d.resumo.totalAtividades, 37);
    expect(d.resumo.distanciaTotalKm, 147.3);
    expect(d.resumo.tempoTotalMin, 1840);

    final a = d.proximasAventuras.single;
    expect(a.percurso.nome, 'Passadiços do Paiva');
    expect(a.percurso.dificuldade, Difficulty.moderada);
    expect(a.estado, AdventureStatus.planeada);
    expect(a.participantes.map((p) => p.nome), ['Ana Ferreira', 'Rui Costa']);
    expect(a.participantes.last.email, isNull);
    expect(a.dataHora.hour, 9);
    expect(a.dataHora.minute, 30);

    final t = d.percursosRecomendados.single;
    expect(t.distanciaKm, 49.0); // veio como inteiro (49)
    expect(t.tipo, TrailType.bicicleta);
    expect(t.imagemUrl, isNull);
    expect(t.isFavorito, isFalse);
  });

  test('listas vazias são aceites', () {
    final d = DashboardData.fromJson(dashboardJson(vazio: true));
    expect(d.proximasAventuras, isEmpty);
    expect(d.percursosRecomendados, isEmpty);
    expect(d.resumo.distanciaTotalKm, 0);
  });

  test('valor desconhecido de enum lança erro (o service converte em resposta inválida)', () {
    final json = dashboardJson();
    ((json['percursos_recomendados'] as List).first as Map<String, dynamic>)['tipo'] = 'voar';
    expect(() => DashboardData.fromJson(json), throwsA(anything));
  });

  test('User.iniciais', () {
    const ana = User(id: 1, nome: 'Ana Maria Ferreira', email: 'a@b.pt');
    expect(ana.iniciais, 'AF');
    expect(const User(id: 2, nome: 'Rui', email: 'r@b.pt').iniciais, 'R');
  });
}
