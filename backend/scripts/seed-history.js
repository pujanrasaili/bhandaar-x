// Adds a week of SAMPLE sales history so the viva dashboard chart has something to show.
// It is demo data, not real sales: say so when you present it.
// Run after `npm run fresh`. Run `npm run fresh` again before any evaluation session.
const prisma = require('../src/config/db');
const { toPaisa } = require('../src/utils/money');
const { lastNepalDays } = require('../src/utils/dates');

const SHOP_ID = 'default-shop-001';

// [days ago, items as [sku, quantity]]. Fixed, so the demo looks the same every time.
const PLAN = [
  [6, [['OIL-1L', 3], ['SUGAR-1KG', 5]]],
  [6, [['NOODLE-WW', 12]]],
  [5, [['RICE-5KG', 2], ['SALT-1KG', 6]]],
  [5, [['SOAP-BATH', 4], ['NOODLE-WW', 10]]],
  [4, [['DAL-1KG', 4]]],
  [3, [['OIL-1L', 4], ['DET-500', 3]]],
  [3, [['SUGAR-1KG', 8], ['SALT-1KG', 5]]],
  [3, [['RICE-5KG', 1]]],
  [2, [['NOODLE-WW', 20]]],
  [2, [['OIL-1L', 2], ['SOAP-BATH', 5]]],
  [1, [['RICE-5KG', 3], ['SUGAR-1KG', 6]]],
  [1, [['DET-500', 2], ['SALT-1KG', 4], ['NOODLE-WW', 15]]],
];

async function main() {
  if (process.env.NODE_ENV === 'production') throw new Error('Refusing to run in production');

  const existing = await prisma.sale.count({
    where: { shopId: SHOP_ID, clientRequestId: { startsWith: 'history-' } },
  });
  if (existing > 0) {
    console.log('Sample history is already there. Run npm run fresh to start over.');
    return;
  }

  const [owner, staff, products] = await Promise.all([
    prisma.user.findFirst({ where: { shopId: SHOP_ID, username: 'admin' } }),
    prisma.user.findFirst({ where: { shopId: SHOP_ID, username: 'staff' } }),
    prisma.product.findMany({ where: { shopId: SHOP_ID, isActive: true } }),
  ]);
  if (!owner || !staff) throw new Error('Run npm run fresh first');
  const bySku = new Map(products.map((p) => [p.sku, p]));
  const dates = lastNepalDays(7); // oldest first, today last

  // Keep the story in order: opening stock and the credit purchases happened a week ago,
  // before any of the sample sales below.
  const weekAgo = new Date(new Date(`${dates[0]}T09:00:00+05:45`).getTime() - 24 * 60 * 60 * 1000);
  const hourLater = new Date(weekAgo.getTime() + 60 * 60 * 1000);
  await prisma.stockMovement.updateMany({
    where: { shopId: SHOP_ID, purchaseId: null, saleId: null },
    data: { createdAt: weekAgo },
  });
  await prisma.stockMovement.updateMany({
    where: { shopId: SHOP_ID, purchaseId: { not: null } },
    data: { createdAt: hourLater },
  });
  await prisma.purchase.updateMany({ where: { shopId: SHOP_ID }, data: { createdAt: hourLater } });

  const perDay = {};
  for (const [daysAgo, lines] of PLAN) {
    const date = dates[6 - daysAgo];
    const n = (perDay[date] = (perDay[date] || 0) + 1);
    const when = new Date(new Date(`${date}T10:00:00+05:45`).getTime() + n * 47 * 60 * 1000);
    const seller = n % 2 === 1 ? staff : owner;

    await prisma.$transaction(async (tx) => {
      const items = lines.map(([sku, qty]) => {
        const p = bySku.get(sku);
        if (!p) throw new Error(`Missing demo product ${sku}: run npm run fresh first`);
        return { p, qty, unit: toPaisa(p.sellingPrice), cost: toPaisa(p.costPrice) };
      });
      const total = items.reduce((sum, i) => sum + i.unit * i.qty, 0);

      const sale = await tx.sale.create({
        data: {
          shopId: SHOP_ID,
          userId: seller.id,
          clientRequestId: `history-${date}-${n}`,
          totalAmount: total / 100,
          createdAt: when,
        },
      });

      for (const i of items) {
        const taken = await tx.product.updateMany({
          where: { id: i.p.id, stockQty: { gte: i.qty } },
          data: { stockQty: { decrement: i.qty } },
        });
        if (taken.count === 0) throw new Error(`Not enough stock of ${i.p.name} for the sample history`);
        const { stockQty: after } = await tx.product.findUnique({
          where: { id: i.p.id },
          select: { stockQty: true },
        });

        await tx.saleItem.create({
          data: {
            saleId: sale.id,
            productId: i.p.id,
            quantity: i.qty,
            unitPrice: i.unit / 100,
            unitCost: i.cost / 100,
            lineTotal: (i.unit * i.qty) / 100,
          },
        });
        await tx.stockMovement.create({
          data: {
            shopId: SHOP_ID,
            productId: i.p.id,
            userId: seller.id,
            saleId: sale.id,
            type: 'OUT',
            quantity: i.qty,
            quantityBefore: after + i.qty,
            quantityAfter: after,
            note: 'Sale',
            createdAt: when,
          },
        });
      }
    });
  }
  console.log(`Added ${PLAN.length} sample sales over the last 6 days.`);
}

main()
  .catch((e) => {
    console.error(e.message);
    process.exit(1);
  })
  .finally(() => prisma.$disconnect());
