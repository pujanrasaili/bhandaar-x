const jwt = require('jsonwebtoken');
const prisma = require('../config/db');
const { jwtSecret } = require('../config/env');
const HttpError = require('../utils/httpError');

// Verifies the Bearer token, then loads the user from the database so
// role changes and deactivation take effect immediately
async function authenticate(req, res, next) {
  try {
    const [scheme, token] = (req.headers.authorization || '').split(' ');
    if (scheme !== 'Bearer' || !token) {
      throw new HttpError(401, 'Authentication required');
    }

    let payload;
    try {
      payload = jwt.verify(token, jwtSecret, { algorithms: ['HS256'] });
    } catch {
      throw new HttpError(401, 'Invalid or expired token');
    }

    const user = await prisma.user.findUnique({
      where: { id: payload.sub },
      select: {
              id: true,
              shopId: true,
              username: true,
              fullName: true,
              role: true,
              isActive: true,
              authVersion: true,
    },
    });
    if (!user || !user.isActive) {
    throw new HttpError(401, 'Invalid or expired token');
}

    if (payload.authVersion !== user.authVersion) {
    throw new HttpError(401, 'Invalid or expired token');
    }

    req.user = user;
    next();
  } catch (err) {
    next(err);
  }
}

// Use after authenticate, for example: requireRole('ADMIN')
const requireRole = (...roles) => (req, res, next) => {
  if (!req.user) return next(new HttpError(401, 'Authentication required'));
  if (!roles.includes(req.user.role)) {
    return next(new HttpError(403, 'You do not have permission to perform this action'));
  }
  next();
};

module.exports = { authenticate, requireRole };