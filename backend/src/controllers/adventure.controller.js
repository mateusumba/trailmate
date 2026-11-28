const adventureModel = require('../models/adventure.model');
const routeModel = require('../models/route.model');
const HttpError = require('../utils/httpError');
const { parseId } = require('../utils/params');
const { Validator } = require('../validators/validator');
const { ESTADOS } = require('../utils/constants');

// Valida filtros opcionais da agenda: ?estado=&de=AAAA-MM-DD&ate=AAAA-MM-DD
function filtros(query) {
  const v = new Validator(query)
    .oneOf('estado', ESTADOS, { label: 'O estado', required: false })
    .date('de', { label: 'A data inicial', required: false })
    .date('ate', { label: 'A data final', required: false });
  if (v.errors.length) throw new HttpError(400, 'Filtros inválidos.', v.errors);
  return Object.fromEntries(Object.entries(v.value).filter(([, x]) => x !== null));
}

// Devolve a aventura se existir e pertencer ao utilizador autenticado.
async function obterPropria(req) {
  const adv = await adventureModel.findById(parseId(req.params.id));
  if (!adv) throw new HttpError(404, 'Aventura não encontrada.');
  if (adv.user_id !== req.user.id) throw new HttpError(403, 'Não tens permissão para aceder a esta aventura.');
  return adv;
}

async function garantirPercurso(routeId, userId) {
  if (!(await routeModel.findById(routeId, userId))) throw new HttpError(404, 'Percurso não encontrado.');
}

async function list(req, res) {
  res.json(await adventureModel.list(req.user.id, filtros(req.query)));
}

async function get(req, res) {
  res.json(await obterPropria(req));
}

async function create(req, res) {
  await garantirPercurso(req.body.route_id, req.user.id);
  const id = await adventureModel.create(req.user.id, req.body);
  res.status(201).json(await adventureModel.findById(id));
}

async function update(req, res) {
  const atual = await obterPropria(req);
  await garantirPercurso(req.body.route_id, req.user.id);
  await adventureModel.update(atual.id, req.body, atual.estado);
  res.json(await adventureModel.findById(atual.id));
}

async function updateEstado(req, res) {
  const atual = await obterPropria(req);
  await adventureModel.setEstado(atual.id, req.body.estado);
  res.json(await adventureModel.findById(atual.id));
}

async function remove(req, res) {
  const atual = await obterPropria(req);
  await adventureModel.remove(atual.id);
  res.status(204).end();
}

module.exports = { list, get, create, update, updateEstado, remove };
