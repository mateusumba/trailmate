const pool = require('../config/db');
const { iso } = require('../utils/serialize');

const BASE = `
  SELECT a.id, a.user_id, a.route_id, a.data_hora, a.notas, a.estado, a.criado_em,
         r.nome AS r_nome, r.localizacao AS r_localizacao, r.distancia_km AS r_distancia_km,
         r.duracao_min AS r_duracao_min, r.dificuldade AS r_dificuldade, r.tipo AS r_tipo,
         r.imagem_url AS r_imagem_url
  FROM adventures a
  JOIN routes r ON r.id = a.route_id`;

function toJson(a, participantes) {
  return {
    id: a.id,
    user_id: a.user_id,
    route_id: a.route_id,
    data_hora: iso(a.data_hora),
    notas: a.notas,
    estado: a.estado,
    criado_em: iso(a.criado_em),
    percurso: {
      id: a.route_id, nome: a.r_nome, localizacao: a.r_localizacao, distancia_km: a.r_distancia_km,
      duracao_min: a.r_duracao_min, dificuldade: a.r_dificuldade, tipo: a.r_tipo, imagem_url: a.r_imagem_url,
    },
    participantes,
  };
}

// Junta os participantes a uma lista de aventuras com UMA só query.
async function withParticipants(rows) {
  if (!rows.length) return [];
  const [ps] = await pool.query(
    'SELECT id, adventure_id, nome, email FROM adventure_participants WHERE adventure_id IN (?) ORDER BY id',
    [rows.map((r) => r.id)]
  );
  return rows.map((a) =>
    toJson(a, ps.filter((p) => p.adventure_id === a.id).map(({ id, nome, email }) => ({ id, nome, email })))
  );
}

async function list(userId, { estado, de, ate } = {}) {
  const where = ['a.user_id = ?'];
  const params = [userId];
  if (estado) { where.push('a.estado = ?'); params.push(estado); }
  if (de) { where.push('DATE(a.data_hora) >= ?'); params.push(de); }
  if (ate) { where.push('DATE(a.data_hora) <= ?'); params.push(ate); }
  const [rows] = await pool.query(`${BASE} WHERE ${where.join(' AND ')} ORDER BY a.data_hora ASC, a.id`, params);
  return withParticipants(rows);
}

async function upcoming(userId, limit = 3) {
  const [rows] = await pool.query(
    `${BASE} WHERE a.user_id = ? AND a.estado = 'planeada' AND a.data_hora >= NOW()
     ORDER BY a.data_hora ASC LIMIT ?`,
    [userId, limit]
  );
  return withParticipants(rows);
}

async function findById(id) {
  const [rows] = await pool.query(`${BASE} WHERE a.id = ?`, [id]);
  return (await withParticipants(rows))[0] || null;
}

async function insertParticipants(conn, adventureId, lista) {
  if (!lista.length) return;
  await conn.query('INSERT INTO adventure_participants (adventure_id, nome, email) VALUES ?', [
    lista.map((p) => [adventureId, p.nome, p.email || null]),
  ]);
}

// Cria a aventura e os participantes numa transação (tudo ou nada).
async function create(userId, v) {
  return pool.withTransaction(async (conn) => {
    const [r] = await conn.query(
      'INSERT INTO adventures (user_id, route_id, data_hora, notas, estado) VALUES (?, ?, ?, ?, ?)',
      [userId, v.route_id, v.data_hora, v.notas, v.estado || 'planeada']
    );
    await insertParticipants(conn, r.insertId, v.participantes);
    return r.insertId;
  });
}

// Atualiza a aventura e SUBSTITUI a lista de participantes pela enviada.
async function update(id, v, estadoAtual) {
  return pool.withTransaction(async (conn) => {
    await conn.query('UPDATE adventures SET route_id = ?, data_hora = ?, notas = ?, estado = ? WHERE id = ?', [
      v.route_id, v.data_hora, v.notas, v.estado || estadoAtual, id,
    ]);
    await conn.query('DELETE FROM adventure_participants WHERE adventure_id = ?', [id]);
    await insertParticipants(conn, id, v.participantes);
  });
}

async function setEstado(id, estado) {
  await pool.query('UPDATE adventures SET estado = ? WHERE id = ?', [estado, id]);
}

async function remove(id) {
  await pool.query('DELETE FROM adventures WHERE id = ?', [id]);
}

module.exports = { list, upcoming, findById, create, update, setEstado, remove };
