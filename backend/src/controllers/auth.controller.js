const bcrypt = require('bcryptjs');
const jwt = require('jsonwebtoken');
const prisma = require('../config/db');
const { jwtSecret, jwtExpiresIn } = require('../config/env');
const HttpError = require('../utils/httpError');

const BCRYPT_COST = 10;

// Used when the username does not exist to reduce timing differences.
const DUMMY_HASH = bcrypt.hashSync(
  'not-a-real-password',
  BCRYPT_COST
);

// Return only the user information required by the client.
const toPublicUser = (u) => ({
  id: u.id,
  shopId: u.shopId,
  username: u.username,
  fullName: u.fullName,
  role: u.role,
});

// Generate JWT for login and shop registration.
function createToken(user) {
  return jwt.sign(
    {
      role: user.role,
      shopId: user.shopId,
      authVersion: user.authVersion,
    },
    jwtSecret,
    {
      algorithm: 'HS256',
      subject: user.id,
      expiresIn: jwtExpiresIn,
    }
  );
}

// Authenticate an existing user.
async function login(req, res, next) {
  try {
    const { username, password } = req.body;

    const user = await prisma.user.findUnique({
      where: { username },
    });

    const passwordOk = await bcrypt.compare(
      password,
      user ? user.passwordHash : DUMMY_HASH
    );

    if (!user || !passwordOk || !user.isActive) {
      throw new HttpError(
        401,
        'Invalid username or password'
      );
    }

    res.status(200).json({
      token: createToken(user),
      user: toPublicUser(user),
    });
  } catch (err) {
    next(err);
  }
}

// Register a new shop and its owner.
async function registerShop(req, res, next) {
  try {
    const {
      shopName,
      shopAddress,
      shopPhone,
      fullName,
      username,
      password,
    } = req.body;

    const passwordHash = await bcrypt.hash(
      password,
      BCRYPT_COST
    );

    // Create the shop and owner in a single database operation.
    // Both records are rolled back if registration fails.
    const shop = await prisma.shop.create({
      data: {
        name: shopName,
        address: shopAddress || null,
        phone: shopPhone || null,
        users: {
          create: {
            username,
            fullName,
            passwordHash,
            role: 'ADMIN',
          },
        },
      },
      include: {
        users: true,
      },
    });

    const owner = shop.users[0];

    res.status(201).json({
      token: createToken(owner),
      user: toPublicUser(owner),
    });
  } catch (err) {
    if (err.code === 'P2002') {
      return next(
        new HttpError(
          409,
          'That username is already taken'
        )
      );
    }

    next(err);
  }
}

// Change the password of the currently authenticated user.
async function changePassword(req, res, next) {
  try {
    const { currentPassword, newPassword } = req.body;

    const user = await prisma.user.findUnique({
      where: { id: req.user.id },
    });

    if (!user || !user.isActive) {
      throw new HttpError(401, 'Invalid or expired token');
    }

    // Check whether the session is still valid.
    if (user.authVersion !== req.user.authVersion) {
      throw new HttpError(401, 'Invalid or expired token');
    }

    // Verify the existing password.
    const passwordOk = await bcrypt.compare(
      currentPassword,
      user.passwordHash
    );

    if (!passwordOk) {
      throw new HttpError(
        400,
        'Current password is incorrect'
      );
    }

    // Reject reuse of the existing password.
    if (await bcrypt.compare(newPassword, user.passwordHash)) {
      throw new HttpError(
        400,
        'New password must be different from the current password'
      );
    }

    const passwordHash = await bcrypt.hash(
      newPassword,
      BCRYPT_COST
    );

    // Update the password and invalidate previous sessions together.
    const updated = await prisma.user.updateMany({
      where: {
        id: user.id,
        shopId: req.user.shopId,
        authVersion: req.user.authVersion,
        isActive: true,
      },
      data: {
        passwordHash,
        authVersion: { increment: 1 },
      },
    });

    // Prevent simultaneous password changes from overwriting each other.
    if (updated.count !== 1) {
      throw new HttpError(
        409,
        'Account has changed. Please sign in again.'
      );
    }

    res.status(204).send();
  } catch (err) {
    next(err);
  }
}

// Return the currently authenticated user.
function me(req, res) {
  res.status(200).json({
    user: toPublicUser(req.user),
  });
}

module.exports = {
  login,
  registerShop,
  changePassword,
  me,
};