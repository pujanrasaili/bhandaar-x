const { PrismaClient } = require('@prisma/client');
const bcrypt = require('bcryptjs');

const prisma = new PrismaClient();

async function main() {
  const adminPassword = process.env.SEED_ADMIN_PASSWORD;
  const staffPassword = process.env.SEED_STAFF_PASSWORD;

  // Validate production credentials before any database writes.
  if (process.env.NODE_ENV === 'production') {
    const passwords = [adminPassword, staffPassword];

    if (
      passwords.some(
        (password) =>
          !password ||
          !password.trim() ||
          password.length < 16 ||
          Buffer.byteLength(password, 'utf8') > 72
      ) ||
      adminPassword === staffPassword
    ) {
      throw new Error(
        'Production seeding requires distinct passwords of at least 16 characters and at most 72 UTF-8 bytes.'
      );
    }
  }

  const adminHash = await bcrypt.hash(
    adminPassword || 'admin123',
    10
  );

  const staffHash = await bcrypt.hash(
    staffPassword || 'staff123',
    10
  );

  const shop = await prisma.shop.upsert({
    where: { id: 'default-shop-001' },
    update: {},
    create: {
      id: 'default-shop-001',
      name: 'BhandaarX Demo Pasal',
      address: 'Lalitpur, Nepal',
      phone: '9800000000',
    },
  });

  await prisma.user.upsert({
    where: { username: 'admin' },
    update: {},
    create: {
      shopId: shop.id,
      username: 'admin',
      passwordHash: adminHash,
      fullName: 'Shop Owner',
      role: 'ADMIN',
    },
  });

  await prisma.user.upsert({
    where: { username: 'staff' },
    update: {},
    create: {
      shopId: shop.id,
      username: 'staff',
      passwordHash: staffHash,
      fullName: 'Shop Assistant',
      role: 'STAFF',
    },
  });

  console.log(
    'Demo seed completed. Existing accounts were not modified.'
  );
}

main()
  .catch((e) => {
    console.error(e);
    process.exitCode = 1;
  })
  .finally(() => prisma.$disconnect());