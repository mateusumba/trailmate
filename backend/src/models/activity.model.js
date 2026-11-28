const pool = require('../config/db');
const { iso } = require('../utils/serialize');

const BASE = `
  SELECT ac.id, ac.user_id, ac.route_id, ac.adventure_id, ac.data, ac.distancia_km, ac.duracao_min,
         ac.observacoes, ac.criado_em,
         r.nome AS r_nome, r.tipo AS r_tipo, r.dificuldade AS r_dificuldade,
         r.localizacao AS r_localizacao, r.imagem_url AS r_imagem_url
  FROM activities ac
  JOIN routes r ON r.id = ac.route_id`;

const toJson = (a) => ({
  id: a.id,
  user_id: a.user_id,
  route_id: a.route_id,
  adventure_id: a.adventure_id,
  data: a.data,
  distancia_km: a.distancia_km,
  duracao_min: a.duracao_min,
  observacoes: a.observacoes,
  criado_em: iso(a.criado_em),
  percurso: {
    id: a.route_id, nome: a.r_nome, tipo: a.r_tipo, dificuldade: a.r_dificuldade,
    localizacao: a.r_localizacao, imagem_url: a.r_imagem_url,
  },
});

async function list(userId, { tipo, de, ate } = {}) {
  const where = ['ac.user_id = ?'];
  const params = [userId];
  if (tipo) { where.push('r.tipo = ?'); params.push(tipo); }
  if (de) { where.push('ac.data >= ?'); params.push(de); }
  if (ate) { where.push('ac.data <= ?'); params.push(ate); }
  const [rows] = await pool.query(`${BASE} WHERE ${where.join(' AND ')} ORDER BY ac.data DESC, ac.id DESC`, params);
  return rows.map(toJson);
}

async function findById(id) {
  const [rows] = await pool.query(`${BASE} WHERE ac.id = ?`, [id]);
  return rows[0] ? toJson(rows[0]) : null;
}

// Grava a atividade e, se vier de uma aventura planeada, marca-a como concluída.
async function create(userId, v) {
  return pool.withTransaction(async (conn) => {
    const [r] = await conn.query(
      `INSERT INTO activities (user_id, route_id, adventure_id, data, distancia_km, duracao_min, observacoes)
       VALUES (?, ?, ?, ?, ?, ?, ?)`,
      [userId, v.route_id, v.adventure_id || null, v.data, v.distancia_km, v.duracao_min, v.observacoes]
    );
    if (v.adventure_id) {
      await conn.query(
        "UPDATE adventures SET estado = 'concluida' WHERE id = ? AND user_id = ? AND estado = 'planeada'",
        [v.adventure_id, userId]
      );
    }
    return r.insertId;
  });
}

async function remove(id) {
  await pool.query('DELETE FROM activities WHERE id = ?', [id]);
}

// Totais, totais por tipo e distância dos últimos 6 meses (para os gráficos).
async function stats(userId) {
  const [[totais]] = await pool.query(
    `SELECT COUNT(*) AS total_atividades,
            COALESCE(SUM(distancia_km), 0) AS distancia_total_km,
            COALESCE(SUM(duracao_min), 0) AS tempo_total_min
     FROM activities WHERE user_id = ?`,
    [userId]
  );
  const [porTipo] = await pool.query(
    `SELECT r.tipo, COUNT(*) AS total_atividades,
            SUM(ac.distancia_km) AS distancia_km, SUM(ac.duracao_min) AS tempo_min
     FROM activities ac JOIN routes r ON r.id = ac.route_id
     WHERE ac.user_id = ?
     GROUP BY r.tipo ORDER BY total_atividades DESC, r.tipo`,
    [userId]
  );
  const [porMes] = await pool.query(
    `SELECT DATE_FORMAT(data, '%Y-%m') AS mes, COUNT(*) AS total_atividades, SUM(distancia_km) AS distancia_km
     FROM activities
     WHERE user_id = ? AND data >= DATE_SUB(DATE_FORMAT(CURDATE(), '%Y-%m-01'), INTERVAL 5 MONTH)
     GROUP BY DATE_FORMAT(data, '%Y-%m') ORDER BY mes`,
    [userId]
  );
  return { ...totais, por_tipo: porTipo, por_mes: porMes };
}

module.exports = { list, findById, create, remove, stats };
