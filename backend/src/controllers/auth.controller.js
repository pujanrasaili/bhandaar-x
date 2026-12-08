const bcrypt = require('bcryptjs');
const jwt = require('jsonwebtoken');
const prisma = require('../config/db');
const { jwtSecret, jwtExpiresIn } = require('../config/env');
const HttpError = require('../utils/httpError');

const BCRYPT_COST = 10;

// Prevent username enumeration through password comparison timing.
const DUMMY_HASH = bcrypt.hashSync(
  'not-a-real-password',
  BCRYPT_COST
);

// Return only information safe for the client.
const toPublicUser = (u) => ({
  id: u.id,
  shopId: u.shopId,
  username: u.username,
  fullName: u.fullName,
  role: u.role,
});

// Shared JWT generation for login and registration.
function createToken(user) {
  return jwt.sign(
    { role: user.role, shopId: user.shopId },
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

// Register a new business and its owner atomically.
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

    // A nested Prisma write creates both records
    // atomically. A failed owner creation also
    // rolls back creation of the shop.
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

// Return the currently authenticated user.
function me(req, res) {
  res.status(200).json({
    user: toPublicUser(req.user),
  });
}

module.exports = { login, registerShop, me };