// Needs the API running: node scripts/demo-dues.js
const base = process.env.API_URL || 'http://localhost:5000/api';

async function call(method, path, token, body) {
  const res = await fetch(`${base}${path}`, {
    method,
    headers: { 'Content-Type': 'application/json', ...(token && { Authorization: `Bearer ${token}` }) },
    body: body ? JSON.stringify(body) : undefined,
  });
  const text = await res.text();
  return { status: res.status, data: text ? JSON.parse(text) : null };
}

async function main() {
  const login = await call('POST', '/auth/login', null, {
    username: 'admin',
    password: process.env.ADMIN_PASSWORD || 'admin123',
  });
  if (login.status !== 200) throw new Error('Admin login failed');
  const token = login.data.token;

  const suppliers = (await call('GET', '/suppliers', token)).data.items;
  const products = (await call('GET', '/products?limit=100', token)).data.items;

  const orders = [
    { id: 'demo-dues-1', supplier: 'Himal Traders', sku: 'OIL-1L', quantity: 10, unitCost: 180, paid: 500 },
    { id: 'demo-dues-2', supplier: 'Annapurna Wholesale', sku: 'RICE-5KG', quantity: 5, unitCost: 820, paid: 1000 },
  ];

  for (const o of orders) {
    const supplier = suppliers.find((s) => s.name === o.supplier);
    const product = products.find((p) => p.sku === o.sku);
    if (!supplier || !product) {
      console.log(`Skipped ${o.id}: run seed-demo.js first`);
      continue;
    }
    const res = await call('POST', '/purchases', token, {
      clientRequestId: o.id, // fixed id, so running this twice cannot double the purchase
      supplierId: supplier.id,
      paidAmount: o.paid,
      ...(o.paid > 0 ? { paymentMethod: 'CASH' } : {}),
      items: [{ productId: product.id, quantity: o.quantity, unitCost: o.unitCost }],
    });
    console.log(`${o.supplier}: HTTP ${res.status}`);
  }
}

main().catch((e) => {
  console.error(e.message);
  process.exit(1);
});
