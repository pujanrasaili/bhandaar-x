const router = require('express').Router();
const { authenticate, requireRole } = require('../middleware/auth');
const validate = require('../middleware/validate');
const { createSupplierSchema, updateSupplierSchema, paymentSchema } = require('../validators/supplier.validators');
const ctrl = require('../controllers/supplier.controller');

router.use(authenticate, requireRole('ADMIN'));

router.get('/', ctrl.list);
router.post('/', validate(createSupplierSchema), ctrl.create);
router.get('/:id', ctrl.getOne);
router.patch('/:id', validate(updateSupplierSchema), ctrl.update);
router.post('/:id/payments', validate(paymentSchema), ctrl.addPayment);

module.exports = router;
