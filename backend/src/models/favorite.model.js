const pool = require('../config/db');
const { route: toJson } = require('../utils/serialize');

async function list(userId) {
  const [rows] = await pool.query(
    `SELECT r.*, u.nome AS autor_nome, 1 AS is_favorito, (r.user_id = ?) AS is_dono
     FROM favorites f
     JOIN routes r ON r.id = f.route_id
     JOIN users u ON u.id = r.user_id
     WHERE f.user_id = ?
     ORDER BY f.criado_em DESC, r.id DESC`,
    [userId, userId]
  );
  return rows.map(toJson);
}

// INSERT IGNORE: se já for favorito não dá erro (a operação é idempotente).
async function add(userId, routeId) {
  const [r] = await pool.query('INSERT IGNORE INTO favorites (user_id, route_id) VALUES (?, ?)', [userId, routeId]);
  return r.affectedRows === 1; // true se foi criado agora
}

async function remove(userId, routeId) {
  await pool.query('DELETE FROM favorites WHERE user_id = ? AND route_id = ?', [userId, routeId]);
}

module.exports = { list, add, remove };
