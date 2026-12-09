// Wipes the demo shop's products, sales, purchases, suppliers and extra users, so
// every evaluation session starts from the same clean state.
// Usage: node scripts/reset-demo.js --yes
const prisma = require('../src/config/db');

const SHOP_ID = 'default-shop-001';
const KEEP_USERS = ['admin', 'staff'];

async function main() {
  if (process.env.NODE_ENV === 'production') {
    throw new Error('Refusing to run when NODE_ENV=production');
  }
  if (!process.argv.includes('--yes')) {
    console.log('This permanently deletes the demo shop data.');
    console.log('Take a backup first, then run again with --yes');
    process.exit(1);
  }

  const where = { shopId: SHOP_ID };

  // Children first: stock movements point at sales and purchases, payments and
  // purchases point at suppliers. Sale and purchase items go with their parent.
  const steps = [
    ['stock movements', prisma.stockMovement.deleteMany({ where })],
    ['sales', prisma.sale.deleteMany({ where })],
    ['purchases', prisma.purchase.deleteMany({ where })],
    ['supplier payments', prisma.supplierPayment.deleteMany({ where })],
    ['products', prisma.product.deleteMany({ where })],
    ['suppliers', prisma.supplier.deleteMany({ where })],
    ['customers', prisma.customer.deleteMany({ where })],
    ['extra users', prisma.user.deleteMany({ where: { ...where, username: { notIn: KEEP_USERS } } })],
  ];

  // All or nothing
  const results = await prisma.$transaction(steps.map(([, query]) => query));
  steps.forEach(([label], i) => console.log(`Deleted ${results[i].count} ${label}`));
  console.log('Done. Next: node scripts/seed-demo.js');
}

main()
  .catch((e) => {
    console.error(e.message);
    process.exit(1);
  })
  .finally(() => prisma.$disconnect());
