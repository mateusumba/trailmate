// Ponto de entrada: liga à base de dados e arranca o servidor HTTP.
const app = require('./app');
const pool = require('./src/config/db');
const { port } = require('./src/config/env');

async function main() {
  try {
    await pool.query('SELECT 1');
  } catch (err) {
    console.error(`Não foi possível ligar à base de dados: ${err.message}`);
    console.error('Confirma se o MySQL está a correr e se o .env está correto (npm run db:setup cria as tabelas).');
    process.exit(1);
  }
  // 0.0.0.0 permite acesso do emulador Android (10.0.2.2) e de telemóveis na mesma rede.
  app.listen(port, '0.0.0.0', () => console.log(`TrailMate API a correr em http://localhost:${port}/api`));
}
main();
