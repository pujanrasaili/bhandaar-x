const router = require('express').Router();

const {
  authenticate,
  requireRole,
} = require('../middleware/auth');

const validate = require('../middleware/validate');

const {
  createCustomerSchema,
  updateCustomerSchema,
} = require('../validators/customer.validators');

const ctrl = require('../controllers/customer.controller');

router.use(authenticate);

router.get('/', ctrl.list);

router.post(
  '/',
  validate(createCustomerSchema),
  ctrl.create
);

router.get(
  '/:id/sales',
  requireRole('ADMIN'),
  ctrl.getSales
);

router.get('/:id', ctrl.getOne);

router.patch(
  '/:id',
  requireRole('ADMIN'),
  validate(updateCustomerSchema),
  ctrl.update
);

module.exports = router;