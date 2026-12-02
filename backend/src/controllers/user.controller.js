const bcrypt = require('bcryptjs');
const prisma = require('../config/db');
const HttpError = require('../utils/httpError');

// Same cost as the seed script and the dummy hash in auth.controller.js,
// so login timing never reveals which usernames exist.
const BCRYPT_COST = 10;

const toUserDto = (u) => ({
  id: u.id,
  username: u.username,
  fullName: u.fullName,
  role: u.role,
  isActive: u.isActive,
  createdAt: u.createdAt,
});

async function findOwnUser(req) {
  const user = await prisma.user.findFirst({
    where: { id: req.params.id, shopId: req.user.shopId },
  });
  if (!user) throw new HttpError(404, 'User not found');
  return user;
}

async function list(req, res, next) {
  try {
    const users = await prisma.user.findMany({
      where: { shopId: req.user.shopId },
      orderBy: [{ role: 'asc' }, { createdAt: 'asc' }],
    });
    res.status(200).json({ items: users.map(toUserDto) });
  } catch (err) {
    next(err);
  }
}

// The role is fixed to STAFF here. Nobody can create an extra owner by calling the API.
async function create(req, res, next) {
  try {
    const { username, fullName, password } = req.body;
    const user = await prisma.user.create({
      data: {
        shopId: req.user.shopId,
        username,
        fullName,
        role: 'STAFF',
        passwordHash: await bcrypt.hash(password, BCRYPT_COST),
      },
    });
    res.status(201).json({ user: toUserDto(user) });
  } catch (err) {
    if (err.code === 'P2002') return next(new HttpError(409, 'That username is already taken'));
    next(err);
  }
}

async function update(req, res, next) {
  try {
    const target = await findOwnUser(req);
    const { fullName, isActive } = req.body;
    // Covers "an admin deactivating themselves" too
    if (isActive === false && target.role === 'ADMIN') {
      throw new HttpError(400, 'Owner accounts cannot be deactivated');
    }
    const user = await prisma.user.update({
      where: { id: target.id },
      data: { fullName, isActive }, // undefined fields are left unchanged
    });
    res.status(200).json({ user: toUserDto(user) });
  } catch (err) {
    next(err);
  }
}

async function resetPassword(req, res, next) {
  try {
    const target = await findOwnUser(req);
    await prisma.user.update({
      where: { id: target.id },
      data: { passwordHash: await bcrypt.hash(req.body.password, BCRYPT_COST) },
    });
    res.status(204).send();
  } catch (err) {
    next(err);
  }
}

module.exports = { list, create, update, resetPassword };
