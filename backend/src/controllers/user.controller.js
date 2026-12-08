const bcrypt = require('bcryptjs');
const prisma = require('../config/db');
const HttpError = require('../utils/httpError');

const BCRYPT_COST = 10;

const toUserDto = (u) => ({
  id: u.id,
  username: u.username,
  fullName: u.fullName,
  role: u.role,
  isActive: u.isActive,
  createdAt: u.createdAt,
});

// Find a user belonging to the current shop.
async function findOwnUser(req) {
  const user = await prisma.user.findFirst({
    where: {
      id: req.params.id,
      shopId: req.user.shopId,
    },
  });

  if (!user) {
    throw new HttpError(404, 'User not found');
  }

  return user;
}

// List users belonging to the current shop.
async function list(req, res, next) {
  try {
    const users = await prisma.user.findMany({
      where: { shopId: req.user.shopId },
      orderBy: [
        { role: 'asc' },
        { createdAt: 'asc' },
      ],
    });

    res.status(200).json({
      items: users.map(toUserDto),
    });
  } catch (err) {
    next(err);
  }
}

// Create a staff account.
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

    res.status(201).json({
      user: toUserDto(user),
    });
  } catch (err) {
    if (err.code === 'P2002') {
      return next(
        new HttpError(409, 'That username is already taken')
      );
    }

    next(err);
  }
}

// Update user information or account status.
async function update(req, res, next) {
  try {
    const target = await findOwnUser(req);
    const { fullName, isActive } = req.body;

    if (isActive === false && target.role === 'ADMIN') {
      throw new HttpError(
        400,
        'Owner accounts cannot be deactivated'
      );
    }

    const user = await prisma.user.update({
      where: { id: target.id },
      data: {
        fullName,
        isActive,
        // Invalidate existing sessions when an account is disabled.
        ...(isActive === false
          ? { authVersion: { increment: 1 } }
          : {}),
      },
    });

    res.status(200).json({
      user: toUserDto(user),
    });
  } catch (err) {
    next(err);
  }
}

// Allow the shop owner to reset a staff member's password.
async function resetPassword(req, res, next) {
  try {
    const target = await findOwnUser(req);

    if (target.role !== 'STAFF') {
      throw new HttpError(
        403,
        'Only staff passwords can be reset here'
      );
    }

    const passwordHash = await bcrypt.hash(
      req.body.password,
      BCRYPT_COST
    );

    // Update the password and invalidate previous sessions.
    const updated = await prisma.user.updateMany({
      where: {
        id: target.id,
        shopId: req.user.shopId,
        role: 'STAFF',
      },
      data: {
        passwordHash,
        authVersion: { increment: 1 },
      },
    });

    if (updated.count !== 1) {
      throw new HttpError(409, 'Unable to reset password');
    }

    res.status(204).send();
  } catch (err) {
    next(err);
  }
}

module.exports = {
  list,
  create,
  update,
  resetPassword,
};