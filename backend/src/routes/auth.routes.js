const router = require('express').Router();
const rateLimit = require('express-rate-limit');

const { nodeEnv } = require('../config/env');
const validate = require('../middleware/validate');

const {
  authenticate,
  requireRole,
} = require('../middleware/auth');

const {
  loginSchema,
  registerShopSchema,
} = require('../validators/auth.validators');

const {
  login,
  registerShop,
  me,
} = require('../controllers/auth.controller');

// Preserve the existing login rate limit.
const loginLimiter = rateLimit({
  windowMs: 15 * 60 * 1000,
  limit: nodeEnv === 'production' ? 10 : 100,
  standardHeaders: true,
  legacyHeaders: false,
  message: {
    error: 'Too many login attempts. Please try again in 15 minutes.',
  },
});

// Limit public business registration attempts.
const registrationLimiter = rateLimit({
  windowMs: 60 * 60 * 1000,
  limit: nodeEnv === 'production' ? 5 : 30,
  standardHeaders: true,
  legacyHeaders: false,
  message: {
    error: 'Too many registration attempts. Please try again later.',
  },
});

// Public authentication endpoints.
router.post(
  '/login',
  loginLimiter,
  validate(loginSchema),
  login
);

router.post(
  '/register-shop',
  registrationLimiter,
  validate(registerShopSchema),
  registerShop
);

// Authenticated endpoints.
router.get('/me', authenticate, me);

// Preserve the existing role-protection endpoint.
router.get(
  '/admin-check',
  authenticate,
  requireRole('ADMIN'),
  (req, res) => {
    res.status(200).json({
      message: 'Admin access granted',
    });
  }
);

module.exports = router;