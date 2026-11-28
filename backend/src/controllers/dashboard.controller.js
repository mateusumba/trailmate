const userModel = require('../models/user.model');
const activityModel = require('../models/activity.model');
const adventureModel = require('../models/adventure.model');
const routeModel = require('../models/route.model');

// Junta num só pedido tudo o que o ecrã inicial precisa.
async function get(req, res) {
  const id = req.user.id;
  const [u, stats, proximas, recomendados] = await Promise.all([
    userModel.findById(id),
    activityModel.stats(id),
    adventureModel.upcoming(id, 3),
    routeModel.recommended(id, 5),
  ]);
  res.json({
    utilizador: { id: u.id, nome: u.nome },
    resumo: {
      total_atividades: stats.total_atividades,
      distancia_total_km: stats.distancia_total_km,
      tempo_total_min: stats.tempo_total_min,
    },
    proximas_aventuras: proximas,
    percursos_recomendados: recomendados,
  });
}

module.exports = { get };
