// Run with the API running: node scripts/payment-concurrency-test.js
const base = process.env.API_URL || 'http://localhost:5000/api';

async function main() {
  const login = await fetch(`${base}/auth/login`, {
    method: 'POST',
    headers: { 'Content-Type': 'application/json' },
    body: JSON.stringify({ username: 'admin', password: 'admin123' }),
  });
  const { token } = await login.json();
  const call = (method, path, body) =>
    fetch(`${base}${path}`, {
      method,
      headers: { 'Content-Type': 'application/json', Authorization: `Bearer ${token}` },
      body: body ? JSON.stringify(body) : undefined,
    });
  const stamp = Date.now();

  const supplier = (await (await call('POST', '/suppliers', { name: `Race supplier ${stamp}` })).json()).supplier;
  const products = (await (await call('GET', '/products')).json()).items;

  // Buy goods worth Rs. 1000 on credit
  await call('POST', '/purchases', {
    clientRequestId: `buy-${stamp}`,
    supplierId: supplier.id,
    items: [{ productId: products[0].id, quantity: 10, unitCost: 100 }],
  });

  // Two different payments of the full balance arrive at the same moment
  const pay = (n) =>
    call('POST', `/suppliers/${supplier.id}/payments`, { clientRequestId: `pay-${n}-${stamp}`, amount: 1000 }).then((r) => r.status);
  const results = await Promise.all([pay(1), pay(2)]);

  const after = (await (await call('GET', `/suppliers/${supplier.id}`)).json()).supplier;
  console.log('Two full payments:', results.sort(), 'balance now', after.balance, '(expect, balance 0)');
}

main().catch((e) => { console.error(e); process.exit(1); });
