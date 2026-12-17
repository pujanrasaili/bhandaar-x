const router = require('express').Router();
const rateLimit = require('express-rate-limit');

const {
  nodeEnv,
  allowPublicRegistration,
} = require('../config/env');
const validate = require('../middleware/validate');

const {
  authenticate,
  requireRole,
} = require('../middleware/auth');

const {
  loginSchema,
  registerShopSchema,
  changePasswordSchema,
} = require('../validators/auth.validators');

const {
  login,
  registerShop,
  changePassword,
  me,
} = require('../controllers/auth.controller');

// Limit login attempts.
const loginLimiter = rateLimit({
  windowMs: 15 * 60 * 1000,
  limit: nodeEnv === 'production' ? 10 : 100,
  standardHeaders: true,
  legacyHeaders: false,
  message: {
    error: 'Too many login attempts. Please try again in 15 minutes.',
  },
});

// Limit business registration attempts.
const registrationLimiter = rateLimit({
  windowMs: 60 * 60 * 1000,
  limit: nodeEnv === 'production' ? 5 : 30,
  standardHeaders: true,
  legacyHeaders: false,
  message: {
    error: 'Too many registration attempts. Please try again later.',
  },
});

// Limit password change attempts for each authenticated user.
const passwordChangeLimiter = rateLimit({
  windowMs: 15 * 60 * 1000,
  limit: nodeEnv === 'production' ? 5 : 30,
  keyGenerator: (req) => req.user.id,
  standardHeaders: true,
  legacyHeaders: false,
  message: {
    error: 'Too many password change attempts. Please try again later.',
  },
});

// Public routes.
router.post(
  '/login',
  loginLimiter,
  validate(loginSchema),
  login
);

router.post(
  '/register-shop',
  registrationLimiter,
  (req, res, next) => {
    if (!allowPublicRegistration) {
      return res.status(403).json({
        error: 'Business registration is currently closed.',
      });
    }

    next();
  },
  validate(registerShopSchema),
  registerShop
);
// Authenticated routes.
router.get('/me', authenticate, me);

router.post(
  '/change-password',
  authenticate,
  passwordChangeLimiter,
  validate(changePasswordSchema),
  changePassword
);

// Admin role verification.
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