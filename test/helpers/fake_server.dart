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

// Servidor falso que imita o comportamento REAL do backend para o utilizador autenticado:
// filtros ?q/?tipo/?dificuldade, is_favorito/is_dono por utilizador e os códigos de /favorites.
class FakeServer {
  FakeServer({
    List<Map<String, dynamic>>? trails,
    Iterable<int> favoritos = const [],
    List<Map<String, dynamic>>? adventures,
    List<Map<String, dynamic>>? activities,
  })  : trails = trails ?? defaultTrails(),
        favoritos = [...favoritos],
        adventures = adventures ?? [],
        activities = activities ?? [];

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
  final List<Map<String, dynamic>> adventures; // só user_id 1 é do utilizador autenticado
  final List<Map<String, dynamic>> activities; // atividades do utilizador
  int _proximaAventura = 100;
  int _proximoParticipante = 1000;
  int _proximaAtividade = 500;

  // Controlo dos testes
  bool falharPercursos = false;
  bool falharLeituraFavoritos = false;
  bool falharEscritaFavoritos = false;
  bool percursosNaoAutorizado = false;
  Completer<void>? portaPercursos; // se definido, GET /routes espera por ele
  bool falharAventuras = false; // GET /adventures -> 500
  bool aventurasNaoAutorizado = false; // GET /adventures -> 401
  bool falharEscritaAventuras = false; // POST/PUT/PATCH/DELETE -> 500
  Completer<void>? portaAventuras; // se definido, o próximo GET /adventures espera por ele (uso único)

  // Registo de pedidos
  final List<Map<String, String>> pedidosRoutes = [];
  int pedidosDetalhe = 0;
  int pedidosFavoritos = 0;
  int pedidosDashboard = 0;
  int pedidosDetalheAventura = 0;
  final List<String> pedidosAventuras = []; // query dos GET /adventures (ex.: "estado=planeada")
  final List<String> escritasAventuras = []; // "POST /api/adventures", "DELETE /api/adventures/1"...
  Map<String, dynamic>? ultimoCorpoAventura;

  Map<String, dynamic> _comEstado(Map<String, dynamic> t) => {...t, 'is_favorito': favoritos.contains(t['id']), 'is_dono': t['user_id'] == 1};

  Future<http.Response> handle(http.Request req) async {
    final path = req.url.path;
    final metodo = req.method;

    if (path == '/api/users/me') {
      return jsonResponse({'id': 1, 'nome': 'Ana Ferreira', 'email': 'ana@trailmate.pt', 'criado_em': '2026-11-01T10:00:00'}, 200);
    }
    if (path == '/api/dashboard') {
      pedidosDashboard++;
      final agora = DateTime.now();
      final proximas = adventures
          .where((a) => a['user_id'] == 1 && a['estado'] == 'planeada' && !DateTime.parse(a['data_hora'] as String).isBefore(agora))
          .toList()
        ..sort((a, b) => (a['data_hora'] as String).compareTo(b['data_hora'] as String));
      return jsonResponse({
        'utilizador': {'id': 1, 'nome': 'Ana Ferreira'},
        'resumo': {
          'total_atividades': activities.where((a) => a['user_id'] == 1).length,
          'distancia_total_km': activities.where((a) => a['user_id'] == 1).fold<num>(0, (v, a) => v + (a['distancia_km'] as num)),
          'tempo_total_min': activities.where((a) => a['user_id'] == 1).fold<int>(0, (v, a) => v + (a['duracao_min'] as int)),
        },
        'proximas_aventuras': proximas.take(3).map(_aventuraJson).toList(),
        'percursos_recomendados': [],
      }, 200);
    }
    if (path == '/api/activities' || path.startsWith('/api/activities/')) return _atividades(req);
    if (path == '/api/adventures' || path.startsWith('/api/adventures/')) return _aventuras(req);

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

  // ---------------- atividades (imita os endpoints reais do backend) ----------------
  Map<String, dynamic> _atividadeJson(Map<String, dynamic> a) {
    final t = trails.firstWhere((t) => t['id'] == a['route_id']);
    return {
      'id': a['id'],
      'user_id': a['user_id'],
      'route_id': a['route_id'],
      'adventure_id': a['adventure_id'],
      'data': a['data'],
      'distancia_km': a['distancia_km'],
      'duracao_min': a['duracao_min'],
      'observacoes': a['observacoes'],
      'criado_em': '2026-12-01T10:00:00',
      'percurso': {
        'id': t['id'],
        'nome': t['nome'],
        'tipo': t['tipo'],
        'dificuldade': t['dificuldade'],
        'localizacao': t['localizacao'],
        'imagem_url': t['imagem_url'],
      },
    };
  }

  Future<http.Response> _atividades(http.Request req) async {
    final path = req.url.path;
    final metodo = req.method;
    if (path == '/api/activities' && metodo == 'GET') {
      final tipo = req.url.queryParameters['tipo'];
      final de = req.url.queryParameters['de'];
      final ate = req.url.queryParameters['ate'];
      final lista = activities.where((a) {
        if (a['user_id'] != 1) return false;
        final trail = trails.firstWhere((t) => t['id'] == a['route_id']);
        final data = (a['data'] as String).substring(0, 10);
        return (tipo == null || trail['tipo'] == tipo) &&
            (de == null || data.compareTo(de) >= 0) &&
            (ate == null || data.compareTo(ate) <= 0);
      }).toList()
        ..sort((a, b) => (b['data'] as String).compareTo(a['data'] as String));
      return jsonResponse(lista.map(_atividadeJson).toList(), 200);
    }
    if (path == '/api/activities/stats' && metodo == 'GET') {
      final mine = activities.where((a) => a['user_id'] == 1).toList();
      final byType = <String, Map<String, dynamic>>{};
      final byMonth = <String, Map<String, dynamic>>{};
      for (final a in mine) {
        final trail = trails.firstWhere((t) => t['id'] == a['route_id']);
        final type = trail['tipo'] as String;
        final month = (a['data'] as String).substring(0, 7);
        final t = byType.putIfAbsent(type, () => {'tipo': type, 'total_atividades': 0, 'distancia_km': 0.0, 'tempo_min': 0});
        t['total_atividades'] = (t['total_atividades'] as int) + 1;
        t['distancia_km'] = (t['distancia_km'] as double) + (a['distancia_km'] as num).toDouble();
        t['tempo_min'] = (t['tempo_min'] as int) + (a['duracao_min'] as int);
        final m = byMonth.putIfAbsent(month, () => {'mes': month, 'total_atividades': 0, 'distancia_km': 0.0});
        m['total_atividades'] = (m['total_atividades'] as int) + 1;
        m['distancia_km'] = (m['distancia_km'] as double) + (a['distancia_km'] as num).toDouble();
      }
      return jsonResponse({
        'total_atividades': mine.length,
        'distancia_total_km': mine.fold<num>(0, (v, a) => v + (a['distancia_km'] as num)),
        'tempo_total_min': mine.fold<int>(0, (v, a) => v + (a['duracao_min'] as int)),
        'por_tipo': byType.values.toList(),
        'por_mes': byMonth.values.toList(),
      }, 200);
    }
    if (path == '/api/activities' && metodo == 'POST') {
      final body = jsonDecode(req.body) as Map<String, dynamic>;
      int? routeId = body['route_id'] as int?;
      final adventureId = body['adventure_id'] as int?;
      if (adventureId != null) {
        final matches = adventures.where((a) => a['id'] == adventureId).toList();
        if (matches.isEmpty) return jsonResponse({'erro': 'Aventura não encontrada.'}, 404);
        if (matches.first['user_id'] != 1) return jsonResponse({'erro': 'Não tens permissão para usar esta aventura.'}, 403);
        if (routeId != null && routeId != matches.first['route_id']) {
          return jsonResponse({'erro': 'O percurso não corresponde ao da aventura.'}, 400);
        }
        routeId = matches.first['route_id'] as int;
      }
      if (routeId == null || !trails.any((t) => t['id'] == routeId)) {
        return jsonResponse({'erro': 'Percurso não encontrado.'}, 404);
      }
      final data = body['data'] as String;
      final distance = (body['distancia_km'] as num).toDouble();
      final duration = body['duracao_min'] as int;
      if (distance < 0.1 || distance > 1000 || duration < 1 || duration > 14400) {
        return jsonResponse({'erro': 'Dados inválidos.'}, 400);
      }
      final created = {
        'id': _proximaAtividade++,
        'user_id': 1,
        'route_id': routeId,
        'adventure_id': adventureId,
        'data': data,
        'distancia_km': distance,
        'duracao_min': duration,
        'observacoes': body['observacoes'],
      };
      activities.add(created);
      if (adventureId != null) {
        final a = adventures.firstWhere((a) => a['id'] == adventureId);
        if (a['estado'] == 'planeada') a['estado'] = 'concluida';
      }
      return jsonResponse(_atividadeJson(created), 201);
    }
    final match = RegExp(r'^/api/activities/(\d+)$').firstMatch(path);
    if (match != null) {
      final id = int.parse(match.group(1)!);
      final matches = activities.where((a) => a['id'] == id).toList();
      if (matches.isEmpty) return jsonResponse({'erro': 'Atividade não encontrada.'}, 404);
      final activity = matches.first;
      if (activity['user_id'] != 1) return jsonResponse({'erro': 'Não tens permissão para aceder a esta atividade.'}, 403);
      if (metodo == 'GET') return jsonResponse(_atividadeJson(activity), 200);
      if (metodo == 'DELETE') {
        activities.remove(activity);
        return http.Response('', 204);
      }
    }
    return jsonResponse({'erro': 'Recurso não encontrado.'}, 404);
  }

  // ---------------- aventuras (imita o backend real) ----------------
  // JSON de uma aventura tal como a API o devolve (para os testes criarem modelos).
  Map<String, dynamic> aventuraJson(int id) => _aventuraJson(adventures.firstWhere((a) => a['id'] == id));

  Map<String, dynamic> _aventuraJson(Map<String, dynamic> a) {
    final t = trails.firstWhere((t) => t['id'] == a['route_id']);
    return {
      'id': a['id'],
      'user_id': a['user_id'],
      'route_id': a['route_id'],
      'data_hora': a['data_hora'],
      'notas': a['notas'],
      'estado': a['estado'],
      'criado_em': '2026-11-01T10:00:00',
      'percurso': {
        'id': t['id'],
        'nome': t['nome'],
        'localizacao': t['localizacao'],
        'distancia_km': t['distancia_km'],
        'duracao_min': t['duracao_min'],
        'dificuldade': t['dificuldade'],
        'tipo': t['tipo'],
        'imagem_url': t['imagem_url'],
      },
      'participantes': a['participantes'],
    };
  }

  List<Map<String, String>> _validarAventura(Map<String, dynamic> corpo) {
    final erros = <Map<String, String>>[];
    final rid = corpo['route_id'];
    if (rid is! int || rid < 1) erros.add({'campo': 'route_id', 'mensagem': 'O percurso é obrigatório.'});
    final dh = corpo['data_hora'];
    if (dh is! String || !RegExp(r'^\d{4}-\d{2}-\d{2}[T ]\d{2}:\d{2}(:\d{2})?$').hasMatch(dh)) {
      erros.add({'campo': 'data_hora', 'mensagem': 'A data e hora deve estar no formato AAAA-MM-DDTHH:MM.'});
    }
    final ps = corpo['participantes'];
    if (ps is List) {
      for (var i = 0; i < ps.length; i++) {
        final p = ps[i] as Map;
        if (((p['nome'] ?? '') as String).trim().length < 2) {
          erros.add({'campo': 'participantes[$i].nome', 'mensagem': 'O nome deve ter pelo menos 2 caracteres.'});
        }
        final email = p['email'];
        if (email != null && !(email as String).contains('@')) {
          erros.add({'campo': 'participantes[$i].email', 'mensagem': 'O email não é válido.'});
        }
      }
    }
    return erros;
  }

  List<Map<String, dynamic>> _participantes(dynamic lista) => [
        for (final p in (lista as List? ?? const []))
          {'id': _proximoParticipante++, 'nome': (p as Map)['nome'], 'email': p['email']},
      ];

  String _normalizarDataHora(String v) {
    final t = v.replaceFirst(' ', 'T');
    return t.length == 16 ? '$t:00' : t.substring(0, 19);
  }

  Future<http.Response> _aventuras(http.Request req) async {
    final metodo = req.method;
    final path = req.url.path;

    if (path == '/api/adventures' && metodo == 'GET') {
      pedidosAventuras.add(req.url.query);
      final porta = portaAventuras; // uso único: só o primeiro pedido espera
      if (porta != null) {
        portaAventuras = null;
        await porta.future;
      }
      if (aventurasNaoAutorizado) return jsonResponse({'erro': 'Sessão inválida ou expirada.'}, 401);
      if (falharAventuras) return jsonResponse({'erro': 'Erro interno do servidor.'}, 500);
      final estado = req.url.queryParameters['estado'];
      final lista = adventures.where((a) => a['user_id'] == 1 && (estado == null || a['estado'] == estado)).toList()
        ..sort((a, b) => (a['data_hora'] as String).compareTo(b['data_hora'] as String));
      return jsonResponse(lista.map(_aventuraJson).toList(), 200);
    }

    if (path == '/api/adventures' && metodo == 'POST') {
      escritasAventuras.add('POST $path');
      if (falharEscritaAventuras) return jsonResponse({'erro': 'Erro interno do servidor.'}, 500);
      final corpo = jsonDecode(req.body) as Map<String, dynamic>;
      ultimoCorpoAventura = corpo;
      final erros = _validarAventura(corpo);
      if (erros.isNotEmpty) return jsonResponse({'erro': 'Dados inválidos.', 'detalhes': erros}, 400);
      if (!trails.any((t) => t['id'] == corpo['route_id'])) return jsonResponse({'erro': 'Percurso não encontrado.'}, 404);
      final nova = {
        'id': _proximaAventura++,
        'user_id': 1,
        'route_id': corpo['route_id'],
        'data_hora': _normalizarDataHora(corpo['data_hora'] as String),
        'notas': corpo['notas'],
        'estado': corpo['estado'] ?? 'planeada',
        'participantes': _participantes(corpo['participantes']),
      };
      adventures.add(nova);
      return jsonResponse(_aventuraJson(nova), 201);
    }

    final m = RegExp(r'^/api/adventures/(\d+)(/estado)?$').firstMatch(path);
    if (m == null) return jsonResponse({'erro': 'Recurso não encontrado.'}, 404);
    final id = int.parse(m.group(1)!);
    final existentes = adventures.where((a) => a['id'] == id).toList();

    if (metodo != 'GET' && metodo != 'PUT' && metodo != 'PATCH' && metodo != 'DELETE') {
      return jsonResponse({'erro': 'Recurso não encontrado.'}, 404);
    }
    if (metodo == 'GET') pedidosDetalheAventura++;
    if (metodo != 'GET') {
      escritasAventuras.add('$metodo $path');
      if (falharEscritaAventuras) return jsonResponse({'erro': 'Erro interno do servidor.'}, 500);
    }
    if (existentes.isEmpty) return jsonResponse({'erro': 'Aventura não encontrada.'}, 404);
    final a = existentes.first;
    if (a['user_id'] != 1) return jsonResponse({'erro': 'Não tens permissão para aceder a esta aventura.'}, 403);

    switch (metodo) {
      case 'GET':
        return jsonResponse(_aventuraJson(a), 200);
      case 'PUT':
        {
        final corpo = jsonDecode(req.body) as Map<String, dynamic>;
        ultimoCorpoAventura = corpo;
        final erros = _validarAventura(corpo);
        if (erros.isNotEmpty) return jsonResponse({'erro': 'Dados inválidos.', 'detalhes': erros}, 400);
        if (!trails.any((t) => t['id'] == corpo['route_id'])) return jsonResponse({'erro': 'Percurso não encontrado.'}, 404);
        a['route_id'] = corpo['route_id'];
        a['data_hora'] = _normalizarDataHora(corpo['data_hora'] as String);
        a['notas'] = corpo['notas'];
        a['participantes'] = _participantes(corpo['participantes']);
        return jsonResponse(_aventuraJson(a), 200);
        }
      case 'PATCH':
        {
        final corpo = jsonDecode(req.body) as Map<String, dynamic>;
        ultimoCorpoAventura = corpo;
        if (!['planeada', 'concluida', 'cancelada'].contains(corpo['estado'])) {
          return jsonResponse({'erro': 'Dados inválidos.', 'detalhes': [{'campo': 'estado', 'mensagem': 'O estado é inválido.'}]}, 400);
        }
        a['estado'] = corpo['estado'];
        return jsonResponse(_aventuraJson(a), 200);
        }
      default: // DELETE
        adventures.remove(a);
        return http.Response('', 204);
    }
  }
}

// Aventura no formato interno do servidor falso (ver FakeServer).
Map<String, dynamic> fakeAdventure(
  int id,
  int routeId,
  DateTime quando, {
  String estado = 'planeada',
  int userId = 1,
  String? notas,
  List<Map<String, dynamic>> participantes = const [],
}) =>
    {
      'id': id,
      'user_id': userId,
      'route_id': routeId,
      'data_hora': localIso(quando),
      'notas': notas,
      'estado': estado,
      'participantes': participantes,
    };
