const favoriteModel = require('../models/favorite.model');
const routeModel = require('../models/route.model');
const HttpError = require('../utils/httpError');
const { parseId } = require('../utils/params');

async function list(req, res) {
  res.json(await favoriteModel.list(req.user.id));
}

async function add(req, res) {
  const routeId = parseId(req.params.routeId);
  if (!(await routeModel.findOwner(routeId))) throw new HttpError(404, 'Percurso não encontrado.');
  const criado = await favoriteModel.add(req.user.id, routeId);
  res.status(criado ? 201 : 200).json(await routeModel.findById(routeId, req.user.id));
}

async function remove(req, res) {
  await favoriteModel.remove(req.user.id, parseId(req.params.routeId));
  res.status(204).end();
}

module.exports = { list, add, remove };
