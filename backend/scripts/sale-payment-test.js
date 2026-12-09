const assert = require('node:assert/strict');
const { randomUUID } = require('node:crypto');

const base = process.env.API_URL || 'http://localhost:5000/api';
let passed = 0;

async function request(method, path, token, body) {
  const response = await fetch(base + path, {
    method,
    headers: {
      'Content-Type': 'application/json',
      ...(token && {
        Authorization: `Bearer ${token}`,
      }),
    },
    ...(body !== undefined && {
      body: JSON.stringify(body),
    }),
  });

  const text = await response.text();

  return {
    status: response.status,
    data: text ? JSON.parse(text) : null,
  };
}

function check(name, actual, expected) {
  assert.equal(actual, expected, name);
  console.log(`PASS ${++passed}: ${name}`);
}

const paisa = value => Math.round(Number(value) * 100);

async function main() {
  const login = await request(
    'POST', '/auth/login', null,
    { username: 'admin', password: 'admin123' }
  );

  check('Admin login', login.status, 200);

  const token = login.data.token;
  assert.ok(token);

  const created = await request(
    'POST', '/products', token,
    {
      name: 'TEST Percentage Discount',
      sku: 'TEST-' + randomUUID().slice(0, 8),
      sellingPrice: 99.99,
      costPrice: 60,
      openingStock: 20,
    }
  );

  check('Test product created', created.status, 201);

  const productId = created.data.product.id;

  try {
    const customer = await request(
      'POST', '/customers', token,
      { name: 'TEST Payment Customer' }
    );

    check('Test customer created', customer.status, 201);

    const customerId = customer.data.customer.id;

    const saleBody = {
      clientRequestId: randomUUID(),
      customerId,
      discountRateBps: 1000,
      paymentMethod: 'ESEWA',
      expectedTotal: 269.97,
      items: [{ productId, quantity: 3 }],
    };

    const result = await request(
      'POST', '/sales', token, saleBody
    );

    check('Percentage sale created', result.status, 201);

    const sale = result.data.sale;

    check('Subtotal correct', paisa(sale.subtotalAmount), 29997);
    check('10 percent discount rounded correctly', paisa(sale.discountAmount), 3000);
    check('Percentage preserved', sale.discountPercent, 10);
    check('Payable amount correct', paisa(sale.totalAmount), 26997);
    check('Payment method saved', sale.paymentMethod, 'ESEWA');

    const replay = await request(
      'POST', '/sales', token, saleBody
    );

    check('Duplicate request recognised', replay.status, 200);
    check('Duplicate returns same sale', replay.data.sale.id, sale.id);
    check('Duplicate preserves payment method', replay.data.sale.paymentMethod, 'ESEWA');

    const history = await request(
      'GET', '/customers/' + customerId + '/sales', token
    );

    check('Customer history accessible', history.status, 200);

    const entry = history.data.items.find(s => s.id === sale.id);

    assert.ok(entry);

    check('History preserves payment method', entry.paymentMethod, 'ESEWA');
    check('History preserves percentage', entry.discountPercent, 10);

    const invalidCases = [
      ['Negative percentage', { discountRateBps: -1 }, 400],
      ['Percentage above 100', { discountRateBps: 10001 }, 400],
      ['Fractional basis points', { discountRateBps: 1000.5 }, 400],
      ['Both discount types', { discountAmount: 5 }, 400],
      ['Missing payment method', { paymentMethod: undefined }, 400],
      ['Invalid payment method', { paymentMethod: 'INVALID' }, 400],
      ['Incorrect expected total', { expectedTotal: 1 }, 409],
    ];

    for (const [name, fields, status] of invalidCases) {
      const response = await request(
        'POST', '/sales', token,
        {
          ...saleBody,
          clientRequestId: randomUUID(),
          ...fields,
        }
      );

      check(name + ' rejected', response.status, status);
    }

    const stockCheck = await request(
      'GET', '/products/' + productId, token
    );

    check(
      'Rejected and duplicate sales leave stock unchanged',
      stockCheck.data.product.stockQty,
      17
    );

    for (const method of [
      'CASH',
      'BANK_TRANSFER',
      'ESEWA',
      'KHALTI',
      'OTHER',
    ]) {
      const response = await request(
        'POST', '/sales', token,
        {
          clientRequestId: randomUUID(),
          paymentMethod: method,
          discountAmount: 9.99,
          expectedTotal: 90,
          items: [{ productId, quantity: 1 }],
        }
      );

      check(method + ' accepted', response.status, 201);
      check(method + ' saved', response.data.sale.paymentMethod, method);
      check('Fixed discount remains compatible', paisa(response.data.sale.totalAmount), 9000);
    }

    const freeSale = await request(
      'POST', '/sales', token,
      {
        clientRequestId: randomUUID(),
        discountRateBps: 10000,
        expectedTotal: 0,
        items: [{ productId, quantity: 1 }],
      }
    );

    check('Full discount accepted', freeSale.status, 201);
    check('Full discount total is zero', paisa(freeSale.data.sale.totalAmount), 0);
    check('No payment required for free sale', freeSale.data.sale.paymentMethod, null);

    const finalStock = await request(
      'GET', '/products/' + productId, token
    );

    check('Final inventory correct', finalStock.data.product.stockQty, 11);

    console.log(`\nALL ${passed} SALE PAYMENT CHECKS PASSED`);
  } finally {
    await request(
      'DELETE', '/products/' + productId, token
    );
  }
}

main().catch(error => {
  console.error(error);
  process.exitCode = 1;
});