import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

import 'dashboard_fixtures.dart';

http.Response jsonResponse(Object body, int status) => http.Response.bytes(
      utf8.encode(jsonEncode(body)),
      status,
      headers: {'content-type': 'application/json; charset=utf-8'},
    );

Map<String, dynamic> fakeTrail(
  int id,
  String nome, {
  String localizacao = 'Portugal',
  String tipo = 'caminhada',
  String dificuldade = 'facil',
  num distancia = 10,
  int duracao = 120,
  bool dono = false,
}) =>
    {
      'id': id,
      'user_id': dono ? 1 : 2,
      'nome': nome,
      'descricao': 'Descrição completa do percurso $nome.',
      'localizacao': localizacao,
      'distancia_km': distancia,
      'duracao_min': duracao,
      'dificuldade': dificuldade,
      'tipo': tipo,
      'imagem_url': null,
      'autor_nome': dono ? 'Ana Ferreira' : 'Rui Costa',
      'criado_em': '2026-11-01T10:00:00',
    };

/// Servidor falso que imita o comportamento REAL do backend para o utilizador autenticado:
/// filtros ?q/?tipo/?dificuldade, is_favorito/is_dono por utilizador e os códigos de /favorites.
class FakeServer {
  FakeServer({List<Map<String, dynamic>>? trails, Iterable<int> favoritos = const []})
      : trails = trails ?? defaultTrails(),
        favoritos = [...favoritos];

  static List<Map<String, dynamic>> defaultTrails() => [
        fakeTrail(1, 'Passadiços do Paiva',
            localizacao: 'Arouca', tipo: 'caminhada', dificuldade: 'moderada', distancia: 8.7, duracao: 180, dono: true),
        fakeTrail(2, 'Ecopista do Dão',
            localizacao: 'Viseu – Santa Comba Dão', tipo: 'bicicleta', dificuldade: 'facil', distancia: 49, duracao: 240),
        fakeTrail(3, 'Trail Manteigas – Torre',
            localizacao: 'Serra da Estrela', tipo: 'trail', dificuldade: 'dificil', distancia: 17, duracao: 240),
        fakeTrail(4, 'Passeio Ribeirinho Belém',
            localizacao: 'Lisboa', tipo: 'passeio', dificuldade: 'facil', distancia: 6.5, duracao: 90),
      ];

  final List<Map<String, dynamic>> trails;
  final List<int> favoritos; // mais recente primeiro

  // Controlo dos testes
  bool falharPercursos = false;
  bool falharLeituraFavoritos = false;
  bool falharEscritaFavoritos = false;
  bool percursosNaoAutorizado = false;
  Completer<void>? portaPercursos; // se definido, GET /routes espera por ele

  // Registo de pedidos
  final List<Map<String, String>> pedidosRoutes = [];
  int pedidosDetalhe = 0;
  int pedidosFavoritos = 0;

  Map<String, dynamic> _comEstado(Map<String, dynamic> t) => {...t, 'is_favorito': favoritos.contains(t['id']), 'is_dono': t['user_id'] == 1};

  Future<http.Response> handle(http.Request req) async {
    final path = req.url.path;
    final metodo = req.method;

    if (path == '/api/users/me') {
      return jsonResponse({'id': 1, 'nome': 'Ana Ferreira', 'email': 'ana@trailmate.pt', 'criado_em': '2026-11-01T10:00:00'}, 200);
    }
    if (path == '/api/dashboard') return jsonResponse(dashboardJson(vazio: true), 200);

    if (path == '/api/routes' && metodo == 'GET') {
      pedidosRoutes.add(Map.of(req.url.queryParameters));
      if (portaPercursos != null) await portaPercursos!.future;
      if (percursosNaoAutorizado) return jsonResponse({'erro': 'Sessão inválida ou expirada.'}, 401);
      if (falharPercursos) return jsonResponse({'erro': 'Erro interno do servidor.'}, 500);

      final q = (req.url.queryParameters['q'] ?? '').toLowerCase();
      final tipo = req.url.queryParameters['tipo'];
      final dif = req.url.queryParameters['dificuldade'];
      final lista = trails.where((t) {
        final okQ = q.isEmpty ||
            (t['nome'] as String).toLowerCase().contains(q) ||
            (t['localizacao'] as String).toLowerCase().contains(q);
        return okQ && (tipo == null || t['tipo'] == tipo) && (dif == null || t['dificuldade'] == dif);
      }).toList()
        ..sort((a, b) => (a['nome'] as String).compareTo(b['nome'] as String));
      return jsonResponse(lista.map(_comEstado).toList(), 200);
    }

    final detalhe = RegExp(r'^/api/routes/(\d+)$').firstMatch(path);
    if (detalhe != null && metodo == 'GET') {
      pedidosDetalhe++;
      final id = int.parse(detalhe.group(1)!);
      final t = trails.where((t) => t['id'] == id);
      return t.isEmpty ? jsonResponse({'erro': 'Percurso não encontrado.'}, 404) : jsonResponse(_comEstado(t.first), 200);
    }

    if (path == '/api/favorites' && metodo == 'GET') {
      pedidosFavoritos++;
      if (falharLeituraFavoritos) return jsonResponse({'erro': 'Erro interno do servidor.'}, 500);
      final lista = favoritos.map((id) => trails.firstWhere((t) => t['id'] == id)).map(_comEstado).toList();
      return jsonResponse(lista, 200);
    }

    final fav = RegExp(r'^/api/favorites/(\d+)$').firstMatch(path);
    if (fav != null) {
      if (falharEscritaFavoritos) return jsonResponse({'erro': 'Erro interno do servidor.'}, 500);
      final id = int.parse(fav.group(1)!);
      if (metodo == 'POST') {
        final t = trails.where((t) => t['id'] == id);
        if (t.isEmpty) return jsonResponse({'erro': 'Percurso não encontrado.'}, 404);
        final novo = !favoritos.contains(id);
        if (novo) favoritos.insert(0, id);
        return jsonResponse(_comEstado(t.first), novo ? 201 : 200);
      }
      if (metodo == 'DELETE') {
        favoritos.remove(id);
        return http.Response('', 204);
      }
    }
    return jsonResponse({'erro': 'Recurso não encontrado.'}, 404);
  }
}
