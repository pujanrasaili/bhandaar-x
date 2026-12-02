const router = require('express').Router();
const { authenticate, requireRole } = require('../middleware/auth');
const validate = require('../middleware/validate');
const {
  createUserSchema,
  updateUserSchema,
  resetPasswordSchema,
} = require('../validators/user.validators');
const ctrl = require('../controllers/user.controller');

router.use(authenticate, requireRole('ADMIN'));

router.get('/', ctrl.list);
router.post('/', validate(createUserSchema), ctrl.create);
router.patch('/:id', validate(updateUserSchema), ctrl.update);
router.post('/:id/reset-password', validate(resetPasswordSchema), ctrl.resetPassword);

module.exports = router;
