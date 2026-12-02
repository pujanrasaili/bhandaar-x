const { PrismaClient } = require('@prisma/client');
const bcrypt = require('bcryptjs');

const prisma = new PrismaClient();

async function main() {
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
  if (process.env.NODE_ENV === 'production' && !(process.env.SEED_ADMIN_PASSWORD && process.env.SEED_STAFF_PASSWORD)) {
    throw new Error('Set SEED_ADMIN_PASSWORD and SEED_STAFF_PASSWORD before seeding in production');
  }
  const adminHash = await bcrypt.hash(process.env.SEED_ADMIN_PASSWORD || 'admin123', 10);
  const staffHash = await bcrypt.hash(process.env.SEED_STAFF_PASSWORD || 'staff123', 10);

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

  console.log('Seed completed: users "admin" (admin123) and "staff" (staff123)');
}

main()
  .catch((e) => {
    console.error(e);
    process.exit(1);
  })
  .finally(() => prisma.$disconnect());

