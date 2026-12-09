// Run with the API running: node scripts/concurrency-test.js
const base = process.env.API_URL || 'http://localhost:5000/api';

const post = (token, path, body) =>
  fetch(`${base}${path}`, {
    method: 'POST',
    headers: { 'Content-Type': 'application/json', Authorization: `Bearer ${token}` },
    body: JSON.stringify(body),
  });

async function stockOf(token, id) {
  const res = await fetch(`${base}/products/${id}`, { headers: { Authorization: `Bearer ${token}` } });
  return (await res.json()).product.stockQty;
}

async function main() {
  const login = await fetch(`${base}/auth/login`, {
    method: 'POST',
    headers: { 'Content-Type': 'application/json' },
    body: JSON.stringify({ username: 'admin', password: 'admin123' }),
  });
  const { token } = await login.json();
  const stamp = Date.now();

  // Test 1: two different sales race for the last unit
  const p1 = (await (await post(token, '/products', {
    name: 'Race item', sku: `RACE-${stamp}`, sellingPrice: 10, openingStock: 1,
  })).json()).product;
  const sale = (id) => post(token, '/sales', { paymentMethod: 'CASH', clientRequestId: id, items: [{ productId: p1.id, quantity: 1 }] }).then((r) => r.status);
  const r1 = await Promise.all([sale(`race-a-${stamp}`), sale(`race-b-${stamp}`)]);
  console.log('Last unit, two sales:', r1.sort(), 'stock now', await stockOf(token, p1.id), '(expect, stock 0)');

  // Test 2: the same sale sent twice at the same moment
  const p2 = (await (await post(token, '/products', {
    name: 'Duplicate item', sku: `DUP-${stamp}`, sellingPrice: 10, openingStock: 5,
  })).json()).product;
  const same = () => post(token, '/sales', { paymentMethod: 'CASH', clientRequestId: `dup-${stamp}`, items: [{ productId: p2.id, quantity: 1 }] }).then((r) => r.status);
  const r2 = await Promise.all([same(), same()]);
  console.log('Same sale twice:', r2.sort(), 'stock now', await stockOf(token, p2.id), '(expect, stock 4)');
}

main().catch((e) => { console.error(e); process.exit(1); });
