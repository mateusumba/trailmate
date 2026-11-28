// Dados de exemplo no formato EXATO que a API devolve em GET /dashboard.

String _dois(int n) => n.toString().padLeft(2, '0');

// Data/hora local sem fuso, como a API: 2026-12-01T09:30:00
String localIso(DateTime d) =>
    '${d.year}-${_dois(d.month)}-${_dois(d.day)}T${_dois(d.hour)}:${_dois(d.minute)}:00';

// Amanhã às 09:30 (hora local).
DateTime amanhaas0930() {
  final h = DateTime.now();
  return DateTime(h.year, h.month, h.day + 1, 9, 30);
}

Map<String, dynamic> trailJson({int id = 2, String nome = 'Ecopista do Dão'}) => {
      'id': id,
      'user_id': 2,
      'nome': nome,
      'descricao': 'Antigo canal ferroviário convertido em ciclovia.',
      'localizacao': 'Viseu – Santa Comba Dão',
      'distancia_km': 49, // a API pode devolver inteiros
      'duracao_min': 240,
      'dificuldade': 'facil',
      'tipo': 'bicicleta',
      'imagem_url': null,
      'autor_nome': 'Ana Ferreira',
      'is_favorito': false,
      'is_dono': false,
      'criado_em': '2026-11-01T10:00:00',
    };

Map<String, dynamic> adventureJson() => {
      'id': 1,
      'user_id': 1,
      'route_id': 1,
      'data_hora': localIso(amanhaas0930()),
      'notas': 'Levar água',
      'estado': 'planeada',
      'criado_em': '2026-11-01T10:00:00',
      'percurso': {
        'id': 1,
        'nome': 'Passadiços do Paiva',
        'localizacao': 'Arouca',
        'distancia_km': 8.7,
        'duracao_min': 180,
        'dificuldade': 'moderada',
        'tipo': 'caminhada',
        'imagem_url': null,
      },
      'participantes': [
        {'id': 1, 'nome': 'Ana Ferreira', 'email': 'ana@trailmate.pt'},
        {'id': 2, 'nome': 'Rui Costa', 'email': null},
      ],
    };

Map<String, dynamic> dashboardJson({bool vazio = false}) => vazio
    ? {
        'utilizador': {'id': 1, 'nome': 'Ana Ferreira'},
        'resumo': {'total_atividades': 0, 'distancia_total_km': 0, 'tempo_total_min': 0},
        'proximas_aventuras': [],
        'percursos_recomendados': [],
      }
    : {
        'utilizador': {'id': 1, 'nome': 'Ana Ferreira'},
        'resumo': {'total_atividades': 37, 'distancia_total_km': 147.3, 'tempo_total_min': 1840},
        'proximas_aventuras': [adventureJson()],
        'percursos_recomendados': [trailJson()],
      };
