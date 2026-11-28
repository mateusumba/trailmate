const routeModel = require('../models/route.model');
const HttpError = require('../utils/httpError');
const { parseId } = require('../utils/params');
const { TIPOS, DIFICULDADES } = require('../utils/constants');

async function list(req, res) {
  const { q, tipo, dificuldade } = req.query;
  if (tipo && !TIPOS.includes(tipo)) throw new HttpError(400, `Filtro "tipo" inválido. Valores: ${TIPOS.join(', ')}.`);
  if (dificuldade && !DIFICULDADES.includes(dificuldade)) {
    throw new HttpError(400, `Filtro "dificuldade" inválido. Valores: ${DIFICULDADES.join(', ')}.`);
  }
  res.json(await routeModel.list(req.user.id, { q: q ? String(q).trim() : undefined, tipo, dificuldade }));
}

async function get(req, res) {
  const r = await routeModel.findById(parseId(req.params.id), req.user.id);
  if (!r) throw new HttpError(404, 'Percurso não encontrado.');
  res.json(r);
}

async function create(req, res) {
  const id = await routeModel.create(req.user.id, req.body);
  res.status(201).json(await routeModel.findById(id, req.user.id));
}

// Só o autor pode editar/eliminar o percurso (autorização).
async function garantirDono(req) {
  const id = parseId(req.params.id);
  const r = await routeModel.findOwner(id);
  if (!r) throw new HttpError(404, 'Percurso não encontrado.');
  if (r.user_id !== req.user.id) throw new HttpError(403, 'Só o autor do percurso o pode alterar ou eliminar.');
  return id;
}

async function update(req, res) {
  const id = await garantirDono(req);
  await routeModel.update(id, req.body);
  res.json(await routeModel.findById(id, req.user.id));
}

async function remove(req, res) {
  const id = await garantirDono(req);
  // Se houver aventuras/atividades a usar o percurso, a BD recusa (FK RESTRICT) e o
  // errorHandler devolve 409. Aqui damos uma mensagem mais clara.
  try {
    await routeModel.remove(id);
  } catch (err) {
    if (err.code === 'ER_ROW_IS_REFERENCED_2') {
      throw new HttpError(409, 'Este percurso está associado a aventuras ou atividades e não pode ser eliminado.');
    }
    throw err;
  }
  res.status(204).end();
}

module.exports = { list, get, create, update, remove };
