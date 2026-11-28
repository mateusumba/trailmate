const HttpError = require('./httpError');

// Valida um id de rota (/:id) – tem de ser inteiro positivo.
function parseId(valor) {
  const n = Number(valor);
  if (!Number.isInteger(n) || n <= 0) throw new HttpError(400, 'Identificador inválido.');
  return n;
}
module.exports = { parseId };
