const activityModel = require('../models/activity.model');
const adventureModel = require('../models/adventure.model');
const routeModel = require('../models/route.model');
const HttpError = require('../utils/httpError');
const { parseId } = require('../utils/params');
const { Validator } = require('../validators/validator');
const { TIPOS } = require('../utils/constants');

function filtros(query) {
  const v = new Validator(query)
    .oneOf('tipo', TIPOS, { label: 'O tipo', required: false })
    .date('de', { label: 'A data inicial', required: false })
    .date('ate', { label: 'A data final', required: false });
  if (v.errors.length) throw new HttpError(400, 'Filtros inválidos.', v.errors);
  return Object.fromEntries(Object.entries(v.value).filter(([, x]) => x !== null));
}

async function list(req, res) {
  res.json(await activityModel.list(req.user.id, filtros(req.query)));
}

async function stats(req, res) {
  res.json(await activityModel.stats(req.user.id));
}

async function get(req, res) {
  const a = await activityModel.findById(parseId(req.params.id));
  if (!a) throw new HttpError(404, 'Atividade não encontrada.');
  if (a.user_id !== req.user.id) throw new HttpError(403, 'Não tens permissão para aceder a esta atividade.');
  res.json(a);
}

async function create(req, res) {
  const v = { ...req.body };
  if (v.adventure_id) {
    // A aventura tem de ser do utilizador; o percurso passa a ser o da aventura.
    const adv = await adventureModel.findById(v.adventure_id);
    if (!adv) throw new HttpError(404, 'Aventura não encontrada.');
    if (adv.user_id !== req.user.id) throw new HttpError(403, 'Não tens permissão para usar esta aventura.');
    if (v.route_id && v.route_id !== adv.route_id) {
      throw new HttpError(400, 'Dados inválidos.', [{ campo: 'route_id', mensagem: 'O percurso não corresponde ao da aventura.' }]);
    }
    v.route_id = adv.route_id;
  } else if (!(await routeModel.findOwner(v.route_id))) {
    throw new HttpError(404, 'Percurso não encontrado.');
  }
  const id = await activityModel.create(req.user.id, v);
  res.status(201).json(await activityModel.findById(id));
}

async function remove(req, res) {
  const a = await activityModel.findById(parseId(req.params.id));
  if (!a) throw new HttpError(404, 'Atividade não encontrada.');
  if (a.user_id !== req.user.id) throw new HttpError(403, 'Não tens permissão para eliminar esta atividade.');
  await activityModel.remove(a.id);
  res.status(204).end();
}

module.exports = { list, stats, get, create, remove };
