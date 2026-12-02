const router = require('express').Router();
const { authenticate, requireRole } = require('../middleware/auth');
const validate = require('../middleware/validate');
const { createPurchaseSchema } = require('../validators/purchase.validators');
const ctrl = require('../controllers/purchase.controller');

router.use(authenticate, requireRole('ADMIN'));

router.get('/', ctrl.list);
router.get('/:id', ctrl.getOne);
router.post('/', validate(createPurchaseSchema), ctrl.create);

module.exports = router;
