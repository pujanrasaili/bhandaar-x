// Proves one shop cannot read or change another shop's data.
// Needs the API running and demo data in shop A: npm run fresh, then node scripts/isolation-test.js
const bcrypt = require('bcryptjs');
const prisma = require('../src/config/db');

const base = process.env.API_URL || 'http://localhost:5000/api';
const rows = [];

async function call(method, path, token, body) {
  const res = await fetch(`${base}${path}`, {
    method,
    headers: { 'Content-Type': 'application/json', ...(token && { Authorization: `Bearer ${token}` }) },
    body: body ? JSON.stringify(body) : undefined,
  });
  const text = await res.text();
  return { status: res.status, data: text ? JSON.parse(text) : null };
}

function check(purpose, expected, actual) {
  rows.push({
    No: rows.length + 1,
    Purpose: purpose,
    Expected: expected,
    Actual: actual,
    Result: expected === actual ? 'PASS' : 'FAIL',
  });
}

async function main() {
  const stamp = Date.now();
  const password = `Iso-${stamp}-pw`;

  const login = await call('POST', '/auth/login', null, {
    username: 'admin',
    password: process.env.ADMIN_PASSWORD || 'admin123',
  });
  if (login.status !== 200) throw new Error('Shop A admin login failed');
  const A = login.data.token;

  const productA = (await call('GET', '/products', A)).data.items[0];
  const supplierA = (await call('GET', '/suppliers', A)).data.items[0];
  if (!productA || !supplierA) throw new Error('Run npm run fresh first: shop A needs products and suppliers');

  // Shop B is created directly in the database (there is no sign-up screen yet)
  const shopB = await prisma.shop.create({ data: { name: `Isolation shop ${stamp}` } });
  try {
    await prisma.user.create({
      data: {
        shopId: shopB.id,
        username: `iso_b_${stamp}`,
        fullName: 'Shop B owner',
        role: 'ADMIN',
        passwordHash: await bcrypt.hash(password, 10),
      },
    });
    const loginB = await call('POST', '/auth/login', null, { username: `iso_b_${stamp}`, password });
    const B = loginB.data.token;
    check('Shop B can sign in', 200, loginB.status);

    check("Shop B sees none of shop A's products", 0, (await call('GET', '/products', B)).data.items.length);
    check("Shop B cannot open shop A's product", 404, (await call('GET', `/products/${productA.id}`, B)).status);
    check(
      "Shop B cannot edit shop A's product",
      404,
      (await call('PATCH', `/products/${productA.id}`, B, { name: 'hacked' })).status
    );
    check(
      "Shop B cannot sell shop A's product",
      400,
      (await call('POST', '/sales', B, {
        paymentMethod: "CASH", clientRequestId: `iso-sale-${stamp}`,
        items: [{ productId: productA.id, quantity: 1 }],
      })).status
    );
    check("Shop B cannot read shop A's supplier", 404, (await call('GET', `/suppliers/${supplierA.id}`, B)).status);
    check(
      "Shop B cannot pay shop A's supplier",
      404,
      (await call('POST', `/suppliers/${supplierA.id}/payments`, B, {
        clientRequestId: `iso-pay-${stamp}`,
        amount: 1,
      })).status
    );
    check("Shop B sees none of shop A's sales", 0, (await call('GET', '/sales', B)).data.items.length);
  } finally {
    await prisma.shop.delete({ where: { id: shopB.id } }); // cascades to shop B's users and data
  }

  const stillThere = (await call('GET', `/products/${productA.id}`, A)).data.product.name;
  check("Shop A's product is unchanged", productA.name, stillThere);

  console.log(`Isolation test run at ${new Date().toISOString()}`);
  console.table(rows);
  const failed = rows.filter((r) => r.Result === 'FAIL').length;
  console.log(failed === 0 ? 'ALL CHECKS PASSED' : `${failed} CHECK(S) FAILED`);
  process.exitCode = failed === 0 ? 0 : 1;
}

main()
  .catch((e) => {
    console.error(e.message);
    process.exitCode = 1;
  })
  .finally(() => prisma.$disconnect());
