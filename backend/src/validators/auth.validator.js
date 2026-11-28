const { Validator } = require('./validator');

function registo(body) {
  const v = new Validator(body)
    .text('nome', { label: 'O nome', min: 2, max: 100 })
    .email('email')
    .password('password');
  const confirmar = v.body.confirmar_password;
  if (confirmar !== undefined && confirmar !== v.body.password) {
    v._fail('confirmar_password', 'A confirmação não coincide com a palavra-passe.');
  }
  return v.result();
}

function login(body) {
  const v = new Validator(body).email('email');
  // No login não aplicamos regras de força, só exigimos que venha preenchida.
  if (typeof v.body.password !== 'string' || !v.body.password) v._fail('password', 'A palavra-passe é obrigatória.');
  else v.value.password = v.body.password;
  return v.result();
}

module.exports = { registo, login };
