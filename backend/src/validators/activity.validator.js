const { Validator } = require('./validator');

function atividade(body) {
  const v = new Validator(body)
    .number('route_id', { label: 'O percurso', integer: true, min: 1, required: false })
    .number('adventure_id', { label: 'A aventura', integer: true, min: 1, required: false })
    .date('data', { label: 'A data' })
    .number('distancia_km', { label: 'A distância', min: 0.1, max: 1000 })
    .number('duracao_min', { label: 'A duração', min: 1, max: 14400, integer: true })
    .text('observacoes', { label: 'As observações', max: 1000, required: false });
  if (!v.errors.length && !v.value.route_id && !v.value.adventure_id) {
    v._fail('route_id', 'Indica o percurso ou a aventura.');
  }
  // Não se registam atividades no futuro (tolerância de 1 dia por causa de fusos horários).
  const limite = new Date(Date.now() + 86400000).toISOString().slice(0, 10);
  if (v.value.data && v.value.data > limite) v._fail('data', 'A data não pode ser no futuro.');
  return v.result();
}

module.exports = { atividade };
