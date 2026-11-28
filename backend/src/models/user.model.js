// Acesso à tabela users. Todas as queries usam parâmetros (?) contra SQL injection.
const pool = require('../config/db');

async function create({ nome, email, password_hash }) {
  const [r] = await pool.query('INSERT INTO users (nome, email, password_hash) VALUES (?, ?, ?)', [nome, email, password_hash]);
  return r.insertId;
}
async function findById(id) {
  const [rows] = await pool.query('SELECT id, nome, email, criado_em FROM users WHERE id = ?', [id]);
  return rows[0] || null;
}
async function findByEmail(email) {
  const [rows] = await pool.query('SELECT id, nome, email, password_hash, criado_em FROM users WHERE email = ?', [email]);
  return rows[0] || null;
}
async function findHashById(id) {
  const [rows] = await pool.query('SELECT password_hash FROM users WHERE id = ?', [id]);
  return rows[0]?.password_hash || null;
}
async function updateProfile(id, { nome, email }) {
  await pool.query('UPDATE users SET nome = ?, email = ? WHERE id = ?', [nome, email, id]);
}
async function updatePassword(id, hash) {
  await pool.query('UPDATE users SET password_hash = ? WHERE id = ?', [hash, id]);
}

module.exports = { create, findById, findByEmail, findHashById, updateProfile, updatePassword };
