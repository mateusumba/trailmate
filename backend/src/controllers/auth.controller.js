const bcrypt = require('bcryptjs');
const jwt = require('jsonwebtoken');
const { jwtSecret, jwtExpiresIn } = require('../config/env');
const userModel = require('../models/user.model');
const HttpError = require('../utils/httpError');
const { user: userJson } = require('../utils/serialize');

const gerarToken = (id) => jwt.sign({ sub: id }, jwtSecret, { expiresIn: jwtExpiresIn });

async function register(req, res) {
  const { nome, email, password } = req.body;
  if (await userModel.findByEmail(email)) throw new HttpError(409, 'Já existe uma conta com este email.');
  const password_hash = await bcrypt.hash(password, 10); // 10 = custo do bcrypt
  const id = await userModel.create({ nome, email, password_hash });
  res.status(201).json({ token: gerarToken(id), user: userJson(await userModel.findById(id)) });
}

async function login(req, res) {
  const { email, password } = req.body;
  const u = await userModel.findByEmail(email);
  // Mesma mensagem para email inexistente e password errada (não revela quais emails existem).
  if (!u || !(await bcrypt.compare(password, u.password_hash))) {
    throw new HttpError(401, 'Email ou palavra-passe incorretos.');
  }
  res.json({ token: gerarToken(u.id), user: userJson(u) });
}

module.exports = { register, login };
