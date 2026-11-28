// Pool de ligações ao MySQL. Todas as queries da aplicação passam por aqui.
const mysql = require('mysql2/promise');
const { db } = require('./env');

const pool = mysql.createPool({
  ...db,
  charset: 'utf8mb4',
  waitForConnections: true,
  connectionLimit: 10,
  dateStrings: true,    // datas devolvidas como texto, sem conversões de fuso horário
  decimalNumbers: true, // DECIMAL devolvido como número (e não texto)
});

// Executa várias queries de forma atómica: ou tudo é gravado, ou nada.
pool.withTransaction = async (fn) => {
  const conn = await pool.getConnection();
  try {
    await conn.beginTransaction();
    const result = await fn(conn);
    await conn.commit();
    return result;
  } catch (err) {
    await conn.rollback();
    throw err;
  } finally {
    conn.release();
  }
};

module.exports = pool;
