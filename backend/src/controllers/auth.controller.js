const bcrypt = require('bcryptjs');
const jwt = require('jsonwebtoken');
const prisma = require('../config/db');
const { jwtSecret, jwtExpiresIn } = require('../config/env');
const HttpError = require('../utils/httpError');

// Compared against when the username doesn't exist, so response time
// does not reveal which usernames are valid
const DUMMY_HASH = bcrypt.hashSync('not-a-real-password', 10);

const toPublicUser = (u) => ({
  id: u.id,
  shopId: u.shopId,
  username: u.username,
  fullName: u.fullName,
  role: u.role,
});

async function login(req, res, next) {
  try {
    const { username, password } = req.body;
    const user = await prisma.user.findUnique({ where: { username } });

    const passwordOk = await bcrypt.compare(password, user ? user.passwordHash : DUMMY_HASH);
    if (!user || !passwordOk || !user.isActive) {
      throw new HttpError(401, 'Invalid username or password');
    }

    const token = jwt.sign({ role: user.role, shopId: user.shopId }, jwtSecret, {
      algorithm: 'HS256',
      subject: user.id,
      expiresIn: jwtExpiresIn,
    });

    res.status(200).json({ token, user: toPublicUser(user) });
  } catch (err) {
    next(err);
  }
}

// req.user is set by the authenticate middleware
function me(req, res) {
  res.status(200).json({ user: toPublicUser(req.user) });
}

module.exports = { login, me };