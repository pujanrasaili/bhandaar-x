const router = require('express').Router();
const rateLimit = require('express-rate-limit');
const { nodeEnv } = require('../config/env');
const validate = require('../middleware/validate');
const { authenticate, requireRole } = require('../middleware/auth');
const { loginSchema } = require('../validators/auth.validators');
const { login, me } = require('../controllers/auth.controller');

// Max 10 login attempts per IP every 15 minutes in production (100 in dev)
const loginLimiter = rateLimit({
  windowMs: 15 * 60 * 1000,
  limit: nodeEnv === 'production' ? 10 : 100,
  standardHeaders: true,
  legacyHeaders: false,
  message: { error: 'Too many login attempts. Please try again in 15 minutes.' },
});

router.post('/login', loginLimiter, validate(loginSchema), login);
router.get('/me', authenticate, me);

// Temporary route to prove role protection works (remove later)
router.get('/admin-check', authenticate, requireRole('ADMIN'), (req, res) => {
  res.status(200).json({ message: 'Admin access granted' });
});

module.exports = router;
