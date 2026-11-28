// Cria a base de dados (se não existir), as tabelas e os dados de demonstração.
// Uso:  npm run db:setup          (apaga e recria as tabelas!)
const fs = require('fs');
const path = require('path');
const mysql = require('mysql2/promise');
const { db } = require('../config/env');

async function setupDatabase({ seed = true } = {}) {
  const conn = await mysql.createConnection({
    host: db.host, port: db.port, user: db.user, password: db.password,
    charset: 'utf8mb4', multipleStatements: true,
  });
  try {
    await conn.query(`CREATE DATABASE IF NOT EXISTS \`${db.database}\` CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci`);
    await conn.query(`USE \`${db.database}\``);
    const dir = path.join(__dirname, '..', '..', 'database');
    await conn.query(fs.readFileSync(path.join(dir, 'schema.sql'), 'utf8'));
    if (seed) await conn.query(fs.readFileSync(path.join(dir, 'seed.sql'), 'utf8'));
  } finally {
    await conn.end();
  }
}

module.exports = { setupDatabase };

if (require.main === module) {
  setupDatabase()
    .then(() => console.log(`Base de dados "${db.database}" criada e preenchida com dados de demonstração.`))
    .catch((err) => { console.error('Falha ao preparar a base de dados:', err.message); process.exit(1); });
}
