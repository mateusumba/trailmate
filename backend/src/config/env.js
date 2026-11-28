// Carrega o .env e valida que as variáveis essenciais existem.
// Assim nunca há credenciais no código: tudo vem do ambiente.
require('dotenv').config({ quiet: true });

const obrigatorias = ['DB_HOST', 'DB_USER', 'DB_NAME', 'JWT_SECRET'];
const emFalta = obrigatorias.filter((k) => !process.env[k]);
if (emFalta.length) {
  console.error(`Variáveis de ambiente em falta: ${emFalta.join(', ')}. Copia .env.example para .env.`);
  process.exit(1);
}

module.exports = {
  port: Number(process.env.PORT) || 3000,
  db: {
    host: process.env.DB_HOST,
    port: Number(process.env.DB_PORT) || 3306,
    user: process.env.DB_USER,
    password: process.env.DB_PASSWORD || '',
    database: process.env.DB_NAME,
  },
  jwtSecret: process.env.JWT_SECRET,
  jwtExpiresIn: process.env.JWT_EXPIRES_IN || '7d',
};
