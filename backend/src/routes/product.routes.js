const router = require('express').Router();
const { authenticate, requireRole } = require('../middleware/auth');
const validate = require('../middleware/validate');
const { createProductSchema, updateProductSchema } = require('../validators/product.validators');
const ctrl = require('../controllers/product.controller');

router.use(authenticate);

router.get('/', ctrl.list);
router.get('/upload-signature', requireRole('ADMIN'), ctrl.uploadSignature);
router.get('/:id', ctrl.getOne);
router.post('/', requireRole('ADMIN'), validate(createProductSchema), ctrl.create);
router.get('/:id/movements', requireRole('ADMIN'), ctrl.movements);
router.patch('/:id', requireRole('ADMIN'), validate(updateProductSchema), ctrl.update);
router.delete('/:id', requireRole('ADMIN'), ctrl.remove);

module.exports = router;