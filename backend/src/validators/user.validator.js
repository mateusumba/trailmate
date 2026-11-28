const { Validator } = require('./validator');

function perfil(body) {
  return new Validator(body).text('nome', { label: 'O nome', min: 2, max: 100 }).email('email').result();
}

function alterarPassword(body) {
  const v = new Validator(body);
  if (typeof v.body.password_atual !== 'string' || !v.body.password_atual) {
    v._fail('password_atual', 'A palavra-passe atual é obrigatória.');
  } else v.value.password_atual = v.body.password_atual;
  v.password('password_nova', { label: 'A nova palavra-passe' });
  if (v.body.password_nova && v.body.password_nova === v.body.password_atual) {
    v._fail('password_nova', 'A nova palavra-passe deve ser diferente da atual.');
  }
  return v.result();
}

module.exports = { perfil, alterarPassword };
