// Adds sample shop data. Prices are illustrative demo values, not real market prices.
// Run with: node scripts/seed-demo.js
const prisma = require('../src/config/db');

const SHOP_ID = 'default-shop-001';

const PRODUCTS = [
  { name: 'Sunflower Oil 1L', sku: 'OIL-1L', unit: 'pcs', cost: 180, price: 210, stock: 40, low: 10 },
  { name: 'Basmati Rice 5kg', sku: 'RICE-5KG', unit: 'bag', cost: 820, price: 920, stock: 25, low: 5 },
  { name: 'Sugar 1kg', sku: 'SUGAR-1KG', unit: 'kg', cost: 95, price: 110, stock: 60, low: 15 },
  { name: 'Iodised Salt 1kg', sku: 'SALT-1KG', unit: 'pkt', cost: 22, price: 30, stock: 50, low: 10 },
  { name: 'Wai Wai Noodles', sku: 'NOODLE-WW', unit: 'pkt', cost: 20, price: 25, stock: 120, low: 30 },
  { name: 'Tea Leaves 250g', sku: 'TEA-250', unit: 'pkt', cost: 130, price: 160, stock: 4, low: 6 },
  { name: 'Lentils (Masoor) 1kg', sku: 'DAL-1KG', unit: 'kg', cost: 150, price: 175, stock: 30, low: 8 },
  { name: 'Detergent Powder 500g', sku: 'DET-500', unit: 'pkt', cost: 75, price: 95, stock: 18, low: 5 },
  { name: 'Toothpaste 100g', sku: 'TPASTE-100', unit: 'pcs', cost: 85, price: 105, stock: 0, low: 5 },
  { name: 'Bath Soap', sku: 'SOAP-BATH', unit: 'pcs', cost: 38, price: 50, stock: 35, low: 10 },
];

const SUPPLIERS = [
  { name: 'Himal Traders', phone: '9800000001', address: 'Kathmandu' },
  { name: 'Annapurna Wholesale', phone: '9800000002', address: 'Lalitpur' },
];

async function main() {
  // Hide the test products created by the concurrency scripts
  const hidden = await prisma.product.updateMany({
    where: {
      shopId: SHOP_ID,
      OR: [{ sku: { startsWith: 'RACE-' } }, { sku: { startsWith: 'DUP-' } }],
    },
    data: { isActive: false },
  });
  console.log(`Hid ${hidden.count} test product(s)`);

  let created = 0;
  for (const p of PRODUCTS) {
    const exists = await prisma.product.findFirst({ where: { shopId: SHOP_ID, sku: p.sku } });
    if (exists) continue;

    // Product and its opening-stock movement are saved together, like in the real API
    await prisma.$transaction(async (tx) => {
      const product = await tx.product.create({
        data: {
          shopId: SHOP_ID,
          name: p.name,
          sku: p.sku,
          unit: p.unit,
          costPrice: p.cost,
          sellingPrice: p.price,
          stockQty: p.stock,
          lowStockAlert: p.low,
        },
      });
      if (p.stock > 0) {
        await tx.stockMovement.create({
          data: {
            shopId: SHOP_ID,
            productId: product.id,
            type: 'IN',
            quantity: p.stock,
            quantityBefore: 0,
            quantityAfter: p.stock,
            note: 'Opening stock',
          },
        });
      }
    });
    created++;
  }

  for (const s of SUPPLIERS) {
    const exists = await prisma.supplier.findFirst({ where: { shopId: SHOP_ID, name: s.name } });
    if (!exists) await prisma.supplier.create({ data: { shopId: SHOP_ID, ...s } });
  }

  console.log(`Demo data ready: ${created} new product(s).`);
}

main()
  .catch((e) => {
    console.error(e);
    process.exit(1);
  })
  .finally(() => prisma.$disconnect());
