// Testes de integração: pedidos HTTP reais contra a API e uma BD MySQL real (trailmate_test).
// Executar com:  npm test
process.env.DB_NAME = process.env.DB_NAME_TEST || 'trailmate_test';
process.env.JWT_SECRET = process.env.JWT_SECRET || 'segredo-de-testes';

const { test, before, after } = require('node:test');
const assert = require('node:assert/strict');
const mysql = require('mysql2/promise');
const app = require('../app');
const pool = require('../src/config/db');
const { db } = require('../src/config/env');
const { setupDatabase } = require('../src/scripts/setup-db');

let server;
let base;
const estado = {}; // partilha ids/tokens entre testes (executam por ordem)

async function api(method, path, { token, body } = {}) {
  const res = await fetch(base + path, {
    method,
    headers: { 'Content-Type': 'application/json', ...(token && { Authorization: `Bearer ${token}` }) },
    body: body ? JSON.stringify(body) : undefined,
  });
  const texto = await res.text();
  return { status: res.status, body: texto ? JSON.parse(texto) : null };
}

async function login(email, password = 'Trail1234') {
  const r = await api('POST', '/auth/login', { body: { email, password } });
  assert.equal(r.status, 200);
  return r.body.token;
}

before(async () => {
  await setupDatabase(); // BD de testes limpa + dados de demonstração
  server = app.listen(0);
  base = `http://127.0.0.1:${server.address().port}/api`;
});

after(async () => {
  await new Promise((r) => server.close(r));
  await pool.end();
});

// ---------- Autenticação ----------
test('health responde ok', async () => {
  assert.deepEqual((await api('GET', '/health')).body, { estado: 'ok' });
});

test('rotas protegidas sem token -> 401; token inválido -> 401', async () => {
  assert.equal((await api('GET', '/routes')).status, 401);
  assert.equal((await api('GET', '/routes', { token: 'lixo' })).status, 401);
});

test('registo: validação -> 400 com detalhes por campo', async () => {
  const r = await api('POST', '/auth/register', { body: { nome: 'A', email: 'x', password: '123', confirmar_password: '999' } });
  assert.equal(r.status, 400);
  const campos = r.body.detalhes.map((d) => d.campo).sort();
  assert.deepEqual(campos, ['confirmar_password', 'email', 'nome', 'password']);
});

test('registo cria conta (201), guarda hash e não expõe a password', async () => {
  estado.email = `teste_${Date.now()}@example.com`;
  const r = await api('POST', '/auth/register', {
    body: { nome: 'Teste Aluno', email: estado.email.toUpperCase(), password: 'Segura123', confirmar_password: 'Segura123' },
  });
  assert.equal(r.status, 201);
  assert.ok(r.body.token);
  assert.equal(r.body.user.email, estado.email); // normalizado para minúsculas
  assert.equal(r.body.user.password_hash, undefined);
  estado.token = r.body.token;

  const [[row]] = await pool.query('SELECT password_hash FROM users WHERE email = ?', [estado.email]);
  assert.match(row.password_hash, /^\$2[aby]\$/); // hash bcrypt, nunca texto simples
  assert.notEqual(row.password_hash, 'Segura123');
});

test('registo com email repetido -> 409', async () => {
  const r = await api('POST', '/auth/register', { body: { nome: 'Outro', email: estado.email, password: 'Segura123' } });
  assert.equal(r.status, 409);
});

test('login: credenciais erradas -> 401 (mensagem igual para email e password)', async () => {
  const a = await api('POST', '/auth/login', { body: { email: estado.email, password: 'Errada123' } });
  const b = await api('POST', '/auth/login', { body: { email: 'nao.existe@example.com', password: 'Errada123' } });
  assert.equal(a.status, 401);
  assert.equal(b.status, 401);
  assert.equal(a.body.erro, b.body.erro);
});

test('login correto devolve token que dá acesso a /users/me', async () => {
  const token = await login(estado.email, 'Segura123');
  const r = await api('GET', '/users/me', { token });
  assert.equal(r.status, 200);
  assert.equal(r.body.nome, 'Teste Aluno');
});

// ---------- Percursos ----------
test('listar percursos com pesquisa e filtros', async () => {
  const todos = await api('GET', '/routes', { token: estado.token });
  assert.equal(todos.status, 200);
  assert.equal(todos.body.length, 12);

  const pesquisa = await api('GET', '/routes?q=paiva', { token: estado.token });
  assert.deepEqual(pesquisa.body.map((r) => r.nome), ['Passadiços do Paiva']);

  const filtro = await api('GET', '/routes?tipo=trail&dificuldade=dificil', { token: estado.token });
  assert.deepEqual(filtro.body.map((r) => r.nome), ['Trail Manteigas – Torre']);

  assert.equal((await api('GET', '/routes?tipo=voar', { token: estado.token })).status, 400);
});

test('detalhe de percurso: 200, 404 e id inválido 400', async () => {
  assert.equal((await api('GET', '/routes/1', { token: estado.token })).status, 200);
  assert.equal((await api('GET', '/routes/9999', { token: estado.token })).status, 404);
  assert.equal((await api('GET', '/routes/abc', { token: estado.token })).status, 400);
});

test('criar percurso: validação 400 e sucesso 201', async () => {
  const mau = await api('POST', '/routes', { token: estado.token, body: { nome: 'x', distancia_km: -1, tipo: 'voar' } });
  assert.equal(mau.status, 400);

  const r = await api('POST', '/routes', {
    token: estado.token,
    body: {
      nome: 'Percurso de Teste', descricao: 'Descrição suficientemente longa.', localizacao: 'Lisboa',
      distancia_km: 5.5, duracao_min: 90, dificuldade: 'facil', tipo: 'caminhada',
    },
  });
  assert.equal(r.status, 201);
  assert.equal(r.body.is_dono, true);
  assert.equal(r.body.imagem_url, null);
  estado.routeId = r.body.id;
});

test('editar percurso: autor 200; outro utilizador 403', async () => {
  const corpo = {
    nome: 'Percurso de Teste (editado)', descricao: 'Descrição suficientemente longa.', localizacao: 'Porto',
    distancia_km: 6, duracao_min: 100, dificuldade: 'moderada', tipo: 'trail',
  };
  const ok = await api('PUT', `/routes/${estado.routeId}`, { token: estado.token, body: corpo });
  assert.equal(ok.status, 200);
  assert.equal(ok.body.localizacao, 'Porto');

  const demo = await login('demo@trailmate.pt');
  const proibido = await api('PUT', `/routes/${estado.routeId}`, { token: demo, body: corpo });
  assert.equal(proibido.status, 403);
  assert.equal((await api('DELETE', `/routes/${estado.routeId}`, { token: demo })).status, 403);
});

// ---------- Favoritos ----------
test('favoritos: adicionar, listar, idempotência e remover', async () => {
  const t = estado.token;
  assert.equal((await api('POST', '/favorites/1', { token: t })).status, 201);
  assert.equal((await api('POST', '/favorites/1', { token: t })).status, 200); // já existia
  assert.equal((await api('POST', '/favorites/9999', { token: t })).status, 404);

  const lista = await api('GET', '/favorites', { token: t });
  assert.deepEqual(lista.body.map((r) => r.id), [1]);
  assert.equal(lista.body[0].is_favorito, true);

  // Os favoritos são por utilizador: o demo não vê os deste.
  const demo = await login('demo@trailmate.pt');
  const favDemo = (await api('GET', '/favorites', { token: demo })).body.map((r) => r.id).sort();
  assert.deepEqual(favDemo, [2, 4, 7]); // só os do demo (dados de demonstração)

  assert.equal((await api('DELETE', '/favorites/1', { token: t })).status, 204);
  assert.equal((await api('GET', '/favorites', { token: t })).body.length, 0);
});

// ---------- Aventuras ----------
test('criar aventura com participantes (guardados na BD)', async () => {
  const mau = await api('POST', '/adventures', { token: estado.token, body: { route_id: 1, data_hora: 'ontem' } });
  assert.equal(mau.status, 400);
  const semPercurso = await api('POST', '/adventures', { token: estado.token, body: { route_id: 9999, data_hora: '2030-05-01T09:00' } });
  assert.equal(semPercurso.status, 404);

  const r = await api('POST', '/adventures', {
    token: estado.token,
    body: {
      route_id: 1, data_hora: '2030-05-01T09:00', notas: 'Levar água',
      participantes: [{ nome: 'Rita Lopes', email: 'rita@example.com' }, { nome: 'Pedro Alves' }],
    },
  });
  assert.equal(r.status, 201);
  assert.equal(r.body.estado, 'planeada');
  assert.equal(r.body.data_hora, '2030-05-01T09:00:00');
  assert.equal(r.body.percurso.nome, 'Passadiços do Paiva');
  assert.deepEqual(r.body.participantes.map((p) => p.nome), ['Rita Lopes', 'Pedro Alves']);
  estado.advId = r.body.id;

  const [rows] = await pool.query('SELECT nome FROM adventure_participants WHERE adventure_id = ?', [estado.advId]);
  assert.equal(rows.length, 2);
});

test('agenda lista aventuras do utilizador com filtros', async () => {
  const todas = await api('GET', '/adventures', { token: estado.token });
  assert.equal(todas.body.length, 1);
  assert.equal((await api('GET', '/adventures?estado=cancelada', { token: estado.token })).body.length, 0);
  assert.equal((await api('GET', '/adventures?de=2030-01-01&ate=2030-12-31', { token: estado.token })).body.length, 1);
  assert.equal((await api('GET', '/adventures?de=2030-02-31', { token: estado.token })).status, 400);
});

test('editar aventura substitui participantes; outro utilizador -> 403', async () => {
  const r = await api('PUT', `/adventures/${estado.advId}`, {
    token: estado.token,
    body: { route_id: 6, data_hora: '2030-06-02T10:30', notas: 'Mudou de planos', participantes: [{ nome: 'Só Eu Mesmo' }] },
  });
  assert.equal(r.status, 200);
  assert.equal(r.body.percurso.id, 6);
  assert.deepEqual(r.body.participantes.map((p) => p.nome), ['Só Eu Mesmo']);

  const demo = await login('demo@trailmate.pt');
  const base403 = { route_id: 1, data_hora: '2030-06-02T10:30' };
  assert.equal((await api('GET', `/adventures/${estado.advId}`, { token: demo })).status, 403);
  assert.equal((await api('PUT', `/adventures/${estado.advId}`, { token: demo, body: base403 })).status, 403);
  assert.equal((await api('PATCH', `/adventures/${estado.advId}/estado`, { token: demo, body: { estado: 'cancelada' } })).status, 403);
  assert.equal((await api('DELETE', `/adventures/${estado.advId}`, { token: demo })).status, 403);
});

test('cancelar aventura (PATCH estado)', async () => {
  const r = await api('PATCH', `/adventures/${estado.advId}/estado`, { token: estado.token, body: { estado: 'cancelada' } });
  assert.equal(r.body.estado, 'cancelada');
  assert.equal((await api('PATCH', `/adventures/${estado.advId}/estado`, { token: estado.token, body: { estado: 'xpto' } })).status, 400);
  await api('PATCH', `/adventures/${estado.advId}/estado`, { token: estado.token, body: { estado: 'planeada' } });
});

// ---------- Atividades ----------
test('registar atividade a partir de uma aventura marca-a como concluída', async () => {
  const mau = await api('POST', '/activities', { token: estado.token, body: { data: '2999-01-01', distancia_km: 5, duracao_min: 60, route_id: 1 } });
  assert.equal(mau.status, 400); // futuro

  const demo = await login('demo@trailmate.pt');
  const alheia = await api('POST', '/activities', { token: demo, body: { adventure_id: estado.advId, data: '2026-11-01', distancia_km: 5, duracao_min: 60 } });
  assert.equal(alheia.status, 403); // aventura de outro utilizador

  const r = await api('POST', '/activities', {
    token: estado.token,
    body: { adventure_id: estado.advId, data: '2026-11-10', distancia_km: 24.5, duracao_min: 130, observacoes: 'Correu bem' },
  });
  assert.equal(r.status, 201);
  assert.equal(r.body.route_id, 6); // herdado da aventura
  assert.equal(r.body.percurso.tipo, 'bicicleta');
  estado.actId = r.body.id;

  const adv = await api('GET', `/adventures/${estado.advId}`, { token: estado.token });
  assert.equal(adv.body.estado, 'concluida');
});

test('registar atividade sem aventura e consultar histórico + estatísticas', async () => {
  const r = await api('POST', '/activities', {
    token: estado.token,
    body: { route_id: 4, data: '2026-11-12', distancia_km: 17, duracao_min: 250 },
  });
  assert.equal(r.status, 201);

  const hist = await api('GET', '/activities', { token: estado.token });
  assert.equal(hist.body.length, 2);
  assert.equal(hist.body[0].data, '2026-11-12'); // mais recente primeiro
  assert.equal((await api('GET', '/activities?tipo=trail', { token: estado.token })).body.length, 1);

  const st = await api('GET', '/activities/stats', { token: estado.token });
  assert.equal(st.body.total_atividades, 2);
  assert.equal(st.body.distancia_total_km, 41.5);
  assert.equal(st.body.tempo_total_min, 380);
  assert.deepEqual(st.body.por_tipo.map((t) => t.tipo).sort(), ['bicicleta', 'trail']);
});

test('atividades de outro utilizador não são acessíveis', async () => {
  const demo = await login('demo@trailmate.pt');
  assert.equal((await api('GET', `/activities/${estado.actId}`, { token: demo })).status, 403);
  assert.equal((await api('DELETE', `/activities/${estado.actId}`, { token: demo })).status, 403);
  const histDemo = await api('GET', '/activities', { token: demo });
  assert.equal(histDemo.body.length, 8); // só as 8 atividades do demo
  assert.ok(!histDemo.body.some((a) => a.id === estado.actId));
});

// ---------- Dashboard / perfil ----------
test('dashboard devolve resumo, próximas aventuras e recomendados', async () => {
  const demo = await login('demo@trailmate.pt');
  const r = await api('GET', '/dashboard', { token: demo });
  assert.equal(r.status, 200);
  assert.equal(r.body.utilizador.nome, 'Utilizador Demo');
  assert.equal(r.body.resumo.total_atividades, 8);
  assert.equal(r.body.proximas_aventuras.length, 3);
  assert.ok(r.body.percursos_recomendados.length > 0);
  assert.ok(r.body.percursos_recomendados.every((p) => !p.is_favorito));
});

test('editar perfil e alterar palavra-passe', async () => {
  const t = estado.token;
  const novoEmail = `novo_${estado.email}`;
  const p = await api('PUT', '/users/me', { token: t, body: { nome: 'Nome Novo', email: novoEmail } });
  assert.equal(p.status, 200);
  assert.equal(p.body.nome, 'Nome Novo');
  assert.equal((await api('PUT', '/users/me', { token: t, body: { nome: 'X Y', email: 'demo@trailmate.pt' } })).status, 409);

  const errada = await api('PUT', '/users/me/password', { token: t, body: { password_atual: 'Errada123', password_nova: 'Nova12345' } });
  assert.equal(errada.status, 400);
  const fraca = await api('PUT', '/users/me/password', { token: t, body: { password_atual: 'Segura123', password_nova: 'abc' } });
  assert.equal(fraca.status, 400);
  const ok = await api('PUT', '/users/me/password', { token: t, body: { password_atual: 'Segura123', password_nova: 'Nova12345' } });
  assert.equal(ok.status, 200);

  assert.equal((await api('POST', '/auth/login', { body: { email: novoEmail, password: 'Segura123' } })).status, 401);
  assert.equal((await api('POST', '/auth/login', { body: { email: novoEmail, password: 'Nova12345' } })).status, 200);
});

// ---------- Eliminações e integridade ----------
test('eliminar percurso em uso -> 409; eliminar aventura e percurso próprio -> 204', async () => {
  // O percurso 6 está associado a uma atividade deste utilizador (o 6 é do demo, por isso tentamos com o do demo)
  const demo = await login('demo@trailmate.pt');
  const emUso = await api('DELETE', '/routes/6', { token: demo });
  assert.equal(emUso.status, 409);

  assert.equal((await api('DELETE', `/adventures/${estado.advId}`, { token: estado.token })).status, 204);
  assert.equal((await api('GET', `/adventures/${estado.advId}`, { token: estado.token })).status, 404);
  // a atividade mantém-se, apenas perde a ligação à aventura
  const a = await api('GET', `/activities/${estado.actId}`, { token: estado.token });
  assert.equal(a.body.adventure_id, null);

  assert.equal((await api('DELETE', `/routes/${estado.routeId}`, { token: estado.token })).status, 204);
  assert.equal((await api('GET', `/routes/${estado.routeId}`, { token: estado.token })).status, 404);
  assert.equal((await api('DELETE', `/activities/${estado.actId}`, { token: estado.token })).status, 204);
});

test('JSON inválido -> 400 e rota inexistente -> 404', async () => {
  const res = await fetch(base + '/auth/login', { method: 'POST', headers: { 'Content-Type': 'application/json' }, body: '{mau' });
  assert.equal(res.status, 400);
  assert.equal((await api('GET', '/nao-existe', { token: estado.token })).status, 404);
});

// ---------- Persistência ----------
test('persistência: os dados continuam na BD numa ligação totalmente nova', async () => {
  const conn = await mysql.createConnection({ host: db.host, port: db.port, user: db.user, password: db.password, database: db.database });
  try {
    const [[u]] = await conn.query('SELECT COUNT(*) n FROM users WHERE email LIKE ?', ['novo_teste_%']);
    const [[a]] = await conn.query('SELECT COUNT(*) n FROM activities WHERE observacoes IS NULL AND distancia_km = 17');
    assert.equal(u.n, 1);
    assert.equal(a.n >= 1, true);
  } finally {
    await conn.end();
  }
});
