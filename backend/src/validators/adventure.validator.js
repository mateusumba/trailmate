const { Validator } = require('./validator');
const { ESTADOS } = require('../utils/constants');

// Participantes: lista de { nome, email } (máx. 20). Substitui a lista anterior.
function participantes(v) {
  const lista = v.body.participantes;
  if (lista === undefined || lista === null) {
    v.value.participantes = [];
    return;
  }
  if (!Array.isArray(lista) || lista.length > 20) {
    v._fail('participantes', 'Os participantes devem ser uma lista com no máximo 20 elementos.');
    return;
  }
  const limpos = [];
  lista.forEach((p, i) => {
    const sub = new Validator(p).text('nome', { label: 'O nome', min: 2, max: 100 }).email('email', { required: false });
    sub.errors.forEach((e) => v._fail(`participantes[${i}].${e.campo}`, e.mensagem));
    if (!sub.errors.length) limpos.push({ nome: sub.value.nome, email: sub.value.email });
  });
  v.value.participantes = limpos;
}

function aventura(body) {
  const v = new Validator(body)
    .number('route_id', { label: 'O percurso', integer: true, min: 1 })
    .dateTime('data_hora', { label: 'A data e hora' })
    .text('notas', { label: 'As notas', max: 2000, required: false })
    .oneOf('estado', ESTADOS, { label: 'O estado', required: false });
  if (v.value.estado === null) delete v.value.estado; // sem estado -> mantém o atual / "planeada"
  participantes(v);
  return v.result();
}

function estado(body) {
  return new Validator(body).oneOf('estado', ESTADOS, { label: 'O estado' }).result();
}

module.exports = { aventura, estado };
