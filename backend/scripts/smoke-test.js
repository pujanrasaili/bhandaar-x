// Repeatable API checks. Run with the API running: node scripts/smoke-test.js
const base = process.env.API_URL || 'http://localhost:5000/api';
const rows = [];

async function call(method, path, { token, body } = {}) {
  const res = await fetch(`${base}${path}`, {
    method,
    headers: { 'Content-Type': 'application/json', ...(token && { Authorization: `Bearer ${token}` }) },
    body: body ? JSON.stringify(body) : undefined,
  });
  const text = await res.text();
  return { status: res.status, data: text ? JSON.parse(text) : null };
}

function record(purpose, expected, actual, pass) {
  rows.push({ No: rows.length + 1, Purpose: purpose, Expected: expected, Actual: actual, Result: pass ? 'PASS' : 'FAIL' });
}
const expectStatus = (purpose, res, status) => record(purpose, status, res.status, res.status === status);

async function main() {
  const stamp = Date.now();

  const admin = await call('POST', '/auth/login', {
    body: { username: 'admin', password: process.env.ADMIN_PASSWORD || 'admin123' },
  });
  expectStatus('Admin can sign in', admin, 200);
  const staff = await call('POST', '/auth/login', {
    body: { username: 'staff', password: process.env.STAFF_PASSWORD || 'staff123' },
  });
  expectStatus('Staff can sign in', staff, 200);
  expectStatus(
    'Wrong password is rejected',
    await call('POST', '/auth/login', { body: { username: 'admin', password: 'wrong-password' } }),
    401
  );
  const A = admin.data.token;
  const S = staff.data.token;

  expectStatus('Products need a token', await call('GET', '/products'), 401);

  const adminList = await call('GET', '/products', { token: A });
  const staffList = await call('GET', '/products', { token: S });
  record('Admin product list shows cost price', 'costPrice present', 'checked',
    adminList.data.items.every((i) => 'costPrice' in i));
  record('Staff product list hides cost price', 'costPrice absent', 'checked',
    staffList.data.items.every((i) => !('costPrice' in i)));

  const sku = `SMOKE-${stamp}`;
  const created = await call('POST', '/products', {
    token: A,
    body: { name: 'Smoke test item', sku, sellingPrice: 50, costPrice: 30, openingStock: 3 },
  });
  expectStatus('Admin creates a product', created, 201);
  const id = created.data.product.id;
  const stockOf = async () => (await call('GET', `/products/${id}`, { token: A })).data.product.stockQty;

  expectStatus('Staff cannot create a product', await call('POST', '/products', { token: S, body: { name: 'x' } }), 403);
  expectStatus('Duplicate SKU is rejected', await call('POST', '/products', { token: A, body: { name: 'dup', sku } }), 409);

  const sale = { paymentMethod: 'CASH', clientRequestId: `smoke-${stamp}`, items: [{ productId: id, quantity: 1 }] };
  expectStatus('Staff records a sale', await call('POST', '/sales', { token: S, body: sale }), 201);
  const afterSale = await stockOf();
  record('Stock drops by the quantity sold', 2, afterSale, afterSale === 2);

  expectStatus('Same sale sent again is recognised', await call('POST', '/sales', { token: S, body: sale }), 200);
  const afterRepeat = await stockOf();
  record('Repeated sale does not reduce stock again', 2, afterRepeat, afterRepeat === 2);

  const oversell = { paymentMethod: 'CASH', clientRequestId: `smoke-big-${stamp}`, items: [{ productId: id, quantity: 99 }] };
  expectStatus('Selling more than the stock is rejected', await call('POST', '/sales', { token: S, body: oversell }), 400);
  const afterOversell = await stockOf();
  record('Rejected sale changes nothing', 2, afterOversell, afterOversell === 2);

  // Suppliers, purchases and payments (Admin only)
  const supplier = await call('POST', '/suppliers', { token: A, body: { name: `Smoke supplier ${stamp}` } });
  expectStatus('Admin creates a supplier', supplier, 201);
  const sid = supplier.data.supplier.id;

  const purchase = {
    paymentMethod: 'CASH',
    clientRequestId: `smoke-buy-${stamp}`,
    supplierId: sid,
    paidAmount: 100,
    items: [{ productId: id, quantity: 10, unitCost: 30 }],
  };
  expectStatus('Admin records a purchase on credit', await call('POST', '/purchases', { token: A, body: purchase }), 201);
  const afterBuy = await stockOf();
  record('Purchase adds to stock', 12, afterBuy, afterBuy === 12);

  expectStatus('Same purchase sent again is recognised', await call('POST', '/purchases', { token: A, body: purchase }), 200);
  const afterBuyRepeat = await stockOf();
  record('Repeated purchase does not add stock again', 12, afterBuyRepeat, afterBuyRepeat === 12);

  const balanceOf = async () => (await call('GET', `/suppliers/${sid}`, { token: A })).data.supplier.balance;
  const due = await balanceOf();
  record('Supplier balance = total minus paid', 200, due, due === 200);

  const pay = (n, amount) =>
    call('POST', `/suppliers/${sid}/payments`, { token: A, body: { clientRequestId: `smoke-pay-${n}-${stamp}`, amount } });
  expectStatus('Admin pays part of the balance', await pay(1, 50), 201);
  const afterPay = await balanceOf();
  record('Payment lowers the balance', 150, afterPay, afterPay === 150);
  expectStatus('Paying more than is owed is rejected', await pay(2, 1000), 400);
  expectStatus('Staff cannot record a purchase', await call('POST', '/purchases', { token: S, body: purchase }), 403);

  expectStatus('Staff cannot read suppliers', await call('GET', '/suppliers', { token: S }), 403);
  expectStatus('Staff cannot read the daily summary', await call('GET', '/sales/summary', { token: S }), 403);
  expectStatus('Admin can read the daily summary', await call('GET', '/sales/summary', { token: A }), 200);
  expectStatus('Admin archives the test product', await call('DELETE', `/products/${id}`, { token: A }), 204);

  console.log(`Smoke test run at ${new Date().toISOString()}`);
  console.table(rows);
  const failed = rows.filter((r) => r.Result === 'FAIL').length;
  console.log(failed === 0 ? 'ALL CHECKS PASSED' : `${failed} CHECK(S) FAILED`);
  process.exit(failed === 0 ? 0 : 1);
}

main().catch((e) => {
  console.error(e);
  process.exit(1);
});
