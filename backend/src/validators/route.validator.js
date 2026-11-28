const { Validator } = require('./validator');
const { TIPOS, DIFICULDADES } = require('../utils/constants');

function percurso(body) {
  return new Validator(body)
    .text('nome', { label: 'O nome', min: 3, max: 120 })
    .text('descricao', { label: 'A descrição', min: 10, max: 2000 })
    .text('localizacao', { label: 'A localização', min: 2, max: 150 })
    .number('distancia_km', { label: 'A distância', min: 0.1, max: 1000 })
    .number('duracao_min', { label: 'A duração', min: 1, max: 14400, integer: true })
    .oneOf('dificuldade', DIFICULDADES, { label: 'A dificuldade' })
    .oneOf('tipo', TIPOS, { label: 'O tipo de atividade' })
    .url('imagem_url', { label: 'A imagem' })
    .result();
}

module.exports = { percurso };
