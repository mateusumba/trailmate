const pool = require('../config/db');
const { route: toJson } = require('../utils/serialize');

// is_favorito / is_dono são calculados para o utilizador autenticado.
const BASE = `
  SELECT r.*, u.nome AS autor_nome,
         (f.user_id IS NOT NULL) AS is_favorito,
         (r.user_id = ?) AS is_dono
  FROM routes r
  JOIN users u ON u.id = r.user_id
  LEFT JOIN favorites f ON f.route_id = r.id AND f.user_id = ?`;

async function list(userId, { q, tipo, dificuldade } = {}) {
  const where = [];
  const params = [userId, userId];
  if (q) {
    where.push('(r.nome LIKE ? OR r.localizacao LIKE ?)');
    params.push(`%${q}%`, `%${q}%`);
  }
  if (tipo) { where.push('r.tipo = ?'); params.push(tipo); }
  if (dificuldade) { where.push('r.dificuldade = ?'); params.push(dificuldade); }
  const sql = `${BASE} ${where.length ? 'WHERE ' + where.join(' AND ') : ''} ORDER BY r.nome`;
  const [rows] = await pool.query(sql, params);
  return rows.map(toJson);
}

async function findById(id, userId) {
  const [rows] = await pool.query(`${BASE} WHERE r.id = ?`, [userId, userId, id]);
  return rows[0] ? toJson(rows[0]) : null;
}

async function create(userId, v) {
  const [r] = await pool.query(
    `INSERT INTO routes (user_id, nome, descricao, localizacao, distancia_km, duracao_min, dificuldade, tipo, imagem_url)
     VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?)`,
    [userId, v.nome, v.descricao, v.localizacao, v.distancia_km, v.duracao_min, v.dificuldade, v.tipo, v.imagem_url]
  );
  return r.insertId;
}

async function update(id, v) {
  await pool.query(
    `UPDATE routes SET nome=?, descricao=?, localizacao=?, distancia_km=?, duracao_min=?, dificuldade=?, tipo=?, imagem_url=?
     WHERE id = ?`,
    [v.nome, v.descricao, v.localizacao, v.distancia_km, v.duracao_min, v.dificuldade, v.tipo, v.imagem_url, id]
  );
}

async function remove(id) {
  await pool.query('DELETE FROM routes WHERE id = ?', [id]);
}

// Sugestões para o dashboard: percursos mais guardados que o utilizador ainda não tem nos favoritos.
async function recommended(userId, limit = 5) {
  const [rows] = await pool.query(
    `${BASE}
     WHERE f.user_id IS NULL
     ORDER BY (SELECT COUNT(*) FROM favorites fx WHERE fx.route_id = r.id) DESC, r.id
     LIMIT ?`,
    [userId, userId, limit]
  );
  return rows.map(toJson);
}

// Para validar propriedade (apenas colunas essenciais).
async function findOwner(id) {
  const [rows] = await pool.query('SELECT id, user_id FROM routes WHERE id = ?', [id]);
  return rows[0] || null;
}

module.exports = { list, findById, create, update, remove, recommended, findOwner };
