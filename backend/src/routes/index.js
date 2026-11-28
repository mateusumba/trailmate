// Mapa de endpoints. Tudo o que não é /auth exige JWT (middleware auth).
const router = require('express').Router();
const rateLimit = require('express-rate-limit');
const auth = require('../middleware/auth');
const validate = require('../middleware/validate');

const authCtrl = require('../controllers/auth.controller');
const userCtrl = require('../controllers/user.controller');
const routeCtrl = require('../controllers/route.controller');
const favCtrl = require('../controllers/favorite.controller');
const advCtrl = require('../controllers/adventure.controller');
const actCtrl = require('../controllers/activity.controller');
const dashCtrl = require('../controllers/dashboard.controller');

const vAuth = require('../validators/auth.validator');
const vUser = require('../validators/user.validator');
const vRoute = require('../validators/route.validator');
const vAdv = require('../validators/adventure.validator');
const vAct = require('../validators/activity.validator');

// Limita tentativas de login/registo (proteção básica contra força bruta).
const limiteAuth = rateLimit({
  windowMs: 15 * 60 * 1000,
  limit: 100,
  standardHeaders: true,
  legacyHeaders: false,
  message: { erro: 'Demasiadas tentativas. Tenta novamente mais tarde.' },
});

router.get('/health', (req, res) => res.json({ estado: 'ok' }));

// Autenticação (públicas)
router.post('/auth/register', limiteAuth, validate(vAuth.registo), authCtrl.register);
router.post('/auth/login', limiteAuth, validate(vAuth.login), authCtrl.login);

// A partir daqui: autenticação obrigatória
router.use(auth);

router.get('/dashboard', dashCtrl.get);

router.get('/users/me', userCtrl.me);
router.put('/users/me', validate(vUser.perfil), userCtrl.updateMe);
router.put('/users/me/password', validate(vUser.alterarPassword), userCtrl.changePassword);

router.get('/routes', routeCtrl.list);
router.post('/routes', validate(vRoute.percurso), routeCtrl.create);
router.get('/routes/:id', routeCtrl.get);
router.put('/routes/:id', validate(vRoute.percurso), routeCtrl.update);
router.delete('/routes/:id', routeCtrl.remove);

router.get('/favorites', favCtrl.list);
router.post('/favorites/:routeId', favCtrl.add);
router.delete('/favorites/:routeId', favCtrl.remove);

router.get('/adventures', advCtrl.list);
router.post('/adventures', validate(vAdv.aventura), advCtrl.create);
router.get('/adventures/:id', advCtrl.get);
router.put('/adventures/:id', validate(vAdv.aventura), advCtrl.update);
router.patch('/adventures/:id/estado', validate(vAdv.estado), advCtrl.updateEstado);
router.delete('/adventures/:id', advCtrl.remove);

router.get('/activities', actCtrl.list);
router.get('/activities/stats', actCtrl.stats); // antes de /:id!
router.post('/activities', validate(vAct.atividade), actCtrl.create);
router.get('/activities/:id', actCtrl.get);
router.delete('/activities/:id', actCtrl.remove);

module.exports = router;
