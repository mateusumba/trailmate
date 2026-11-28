// Protege rotas: exige "Authorization: Bearer <token>" válido.
// Se for válido, coloca o id do utilizador em req.user.id.
const jwt = require('jsonwebtoken');
const { jwtSecret } = require('../config/env');
const HttpError = require('../utils/httpError');

module.exports = function auth(req, res, next) {
  const cabecalho = req.headers.authorization || '';
  const [tipo, token] = cabecalho.split(' ');
  if (tipo !== 'Bearer' || !token) {
    throw new HttpError(401, 'Autenticação necessária.');
  }
  try {
    const payload = jwt.verify(token, jwtSecret);
    req.user = { id: Number(payload.sub) };
    next();
  } catch {
    throw new HttpError(401, 'Sessão inválida ou expirada. Inicia sessão novamente.');
  }
};
