const router = require('express').Router();
const { authenticate, requireRole } = require('../middleware/auth');
const validate = require('../middleware/validate');
const { createSaleSchema } = require('../validators/sale.validators');
const ctrl = require('../controllers/sale.controller');

router.use(authenticate);

router.get('/summary', requireRole('ADMIN'), ctrl.summary); // must come before '/:id'
router.get('/trend', requireRole('ADMIN'), ctrl.trend);
router.get('/', ctrl.list);
router.get('/:id', ctrl.getOne);
router.post('/', validate(createSaleSchema), ctrl.create); // Admin and Staff

module.exports = router;

