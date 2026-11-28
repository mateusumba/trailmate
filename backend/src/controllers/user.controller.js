const bcrypt = require('bcryptjs');
const userModel = require('../models/user.model');
const HttpError = require('../utils/httpError');
const { user: userJson } = require('../utils/serialize');

async function me(req, res) {
  const u = await userModel.findById(req.user.id);
  if (!u) throw new HttpError(401, 'Utilizador já não existe.');
  res.json(userJson(u));
}

async function updateMe(req, res) {
  const { nome, email } = req.body;
  const existente = await userModel.findByEmail(email);
  if (existente && existente.id !== req.user.id) throw new HttpError(409, 'Esse email já está a ser usado por outra conta.');
  await userModel.updateProfile(req.user.id, { nome, email });
  res.json(userJson(await userModel.findById(req.user.id)));
}

async function changePassword(req, res) {
  const { password_atual, password_nova } = req.body;
  const hash = await userModel.findHashById(req.user.id);
  if (!hash || !(await bcrypt.compare(password_atual, hash))) {
    throw new HttpError(400, 'Dados inválidos.', [{ campo: 'password_atual', mensagem: 'A palavra-passe atual está incorreta.' }]);
  }
  await userModel.updatePassword(req.user.id, await bcrypt.hash(password_nova, 10));
  res.json({ mensagem: 'Palavra-passe alterada com sucesso.' });
}

module.exports = { me, updateMe, changePassword };
