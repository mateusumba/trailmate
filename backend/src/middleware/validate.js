// Aplica uma função de validação ao body e substitui-o pelos valores já limpos.
const HttpError = require('../utils/httpError');

module.exports = (validador) => (req, res, next) => {
  const { errors, value } = validador(req.body);
  if (errors.length) throw new HttpError(400, 'Dados inválidos.', errors);
  req.body = value;
  next();
};
