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

async function main() {
  const stamp = randomUUID().replaceAll('-', '').slice(0, 8);

  const adminLogin = await request(
    'POST', '/auth/login', null,
    { username: 'admin', password: 'admin123' }
  );

  check('Admin login', adminLogin.status, 200);

  const admin = adminLogin.data.token;

  const staffLogin = await request(
    'POST', '/auth/login', null,
    { username: 'staff', password: 'staff123' }
  );

  check('Staff login', staffLogin.status, 200);

  const staff = staffLogin.data.token;

  // Create a supplier for this test run.
  const supplier = await request(
    'POST', '/suppliers', admin,
    {
      name: 'TEST PR3 Supplier ' + stamp,
      phone: '9800000000',
      address: 'Test address',
    }
  );

  check('Supplier created', supplier.status, 201);

  const supplierId = supplier.data.supplier.id;

  // Create a product associated with the supplier.
  const product = await request(
    'POST', '/products', admin,
    {
      name: 'TEST PR3 Product ' + stamp,
      sku: 'PR3-' + stamp,
      unit: 'pcs',
      sellingPrice: 100,
      costPrice: 50,
      openingStock: 0,
      preferredSupplierId: supplierId,
    }
  );

  check('Product with supplier created', product.status, 201);

  const productId = product.data.product.id;

  try {
    check(
      'Preferred supplier saved',
      product.data.product.preferredSupplierId,
      supplierId
    );

    check(
      'New product starts with zero stock',
      product.data.product.stockQty,
      0
    );

    const staffProduct = await request(
      'GET', '/products/' + productId, staff
    );

    check('Staff can read product', staffProduct.status, 200);

    check(
      'Preferred supplier hidden from staff',
      'preferredSupplierId' in staffProduct.data.product,
      false
    );

    let response = await request(
      'PATCH', '/products/' + productId, admin,
      { preferredSupplierId: null }
    );

    check('Preferred supplier can be removed', response.status, 200);

    check(
      'Supplier association cleared',
      response.data.product.preferredSupplierId,
      null
    );

    response = await request(
      'PATCH', '/products/' + productId, admin,
      { preferredSupplierId: supplierId }
    );

    check('Preferred supplier restored', response.status, 200);

    response = await request(
      'PATCH', '/products/' + productId, admin,
      { preferredSupplierId: randomUUID() }
    );

    check('Unknown supplier rejected', response.status, 404);

    response = await request(
      'PATCH', '/products/' + productId, staff,
      { preferredSupplierId: null }
    );

    check('Staff cannot edit supplier association', response.status, 403);

    // Partial purchase payment.
    const purchaseBody = {
      clientRequestId: randomUUID(),
      supplierId,
      paidAmount: 100,
      paymentMethod: 'ESEWA',
      items: [
        {
          productId,
          quantity: 10,
          unitCost: 50,
        },
      ],
    };

    const partial = await request(
      'POST', '/purchases', admin, purchaseBody
    );

    check('Partially paid purchase recorded', partial.status, 201);

    check(
      'Purchase payment method saved',
      partial.data.purchase.paymentMethod,
      'ESEWA'
    );

    async function stock() {
      const result = await request(
        'GET', '/products/' + productId, admin
      );

      return result.data.product.stockQty;
    }

    async function supplierDetails() {
      const result = await request(
        'GET', '/suppliers/' + supplierId, admin
      );

      return result.data;
    }

    check('Purchase increases stock once', await stock(), 10);

    let details = await supplierDetails();

    check(
      'Partial payment leaves correct balance',
      Number(details.supplier.balance),
      400
    );

    const ledgerEntry = details.ledger.find(
      item => item.type === 'PURCHASE' && item.paidNow === 100
    );

    assert.ok(ledgerEntry);

    check(
      'Supplier history preserves payment method',
      ledgerEntry.method,
      'ESEWA'
    );

    // Repeated request must not double the purchase.
    response = await request(
      'POST', '/purchases', admin, purchaseBody
    );

    check('Duplicate purchase recognised', response.status, 200);

    check('Duplicate does not increase stock', await stock(), 10);

    details = await supplierDetails();

    check(
      'Duplicate does not increase supplier balance',
      Number(details.supplier.balance),
      400
    );

    // Fully paid purchase.
    response = await request(
      'POST', '/purchases', admin,
      {
        ...purchaseBody,
        clientRequestId: randomUUID(),
        paidAmount: 100,
        paymentMethod: 'BANK_TRANSFER',
        items: [
          { productId, quantity: 2, unitCost: 50 },
        ],
      }
    );

    check('Fully paid purchase recorded', response.status, 201);

    check(
      'Bank transfer recorded',
      response.data.purchase.paymentMethod,
      'BANK_TRANSFER'
    );

    details = await supplierDetails();

    check(
      'Fully paid purchase adds no supplier debt',
      Number(details.supplier.balance),
      400
    );

    // Unpaid purchase.
    response = await request(
      'POST', '/purchases', admin,
      {
        ...purchaseBody,
        clientRequestId: randomUUID(),
        paidAmount: 0,
        paymentMethod: undefined,
        items: [
          { productId, quantity: 1, unitCost: 50 },
        ],
      }
    );

    check('Unpaid purchase recorded', response.status, 201);

    check(
      'Unpaid purchase has no payment method',
      response.data.purchase.paymentMethod,
      null
    );

    details = await supplierDetails();

    check(
      'Unpaid purchase increases supplier debt',
      Number(details.supplier.balance),
      450
    );

    // Invalid transactions must leave inventory unchanged.
    const invalidCases = [
      [
        'Missing payment method',
        { paymentMethod: undefined },
      ],
      [
        'Invalid payment method',
        { paymentMethod: 'INVALID' },
      ],
      [
        'Excessive payment',
        { paidAmount: 600 },
      ],
      [
        'Negative payment',
        { paidAmount: -1 },
      ],
      [
        'Payment method on unpaid purchase',
        { paidAmount: 0 },
      ],
    ];

    for (const [name, changes] of invalidCases) {
      response = await request(
        'POST', '/purchases', admin,
        {
          ...purchaseBody,
          clientRequestId: randomUUID(),
          ...changes,
        }
      );

      check(name + ' rejected', response.status, 400);
    }

    response = await request(
      'POST', '/purchases', staff,
      {
        ...purchaseBody,
        clientRequestId: randomUUID(),
      }
    );

    check('Staff cannot record purchase', response.status, 403);

    check('Final inventory is correct', await stock(), 13);

    details = await supplierDetails();

    check(
      'Rejected transactions leave balance unchanged',
      Number(details.supplier.balance),
      450
    );

    // Verify supplier isolation with a second business.
    const registration = await request(
      'POST', '/auth/register-shop', null,
      {
        shopName: 'TEST PR3 Shop ' + stamp,
        fullName: 'Test Owner',
        username: 'pr3' + stamp,
        password: 'Pr3Test!2026',
      }
    );

    check('Second business registered', registration.status, 201);

    const otherToken = registration.data.token;
    assert.ok(otherToken);

    const otherSupplier = await request(
      'POST', '/suppliers', otherToken,
      { name: 'Other shop supplier' }
    );

    check('Second business creates supplier', otherSupplier.status, 201);

    response = await request(
      'PATCH', '/products/' + productId, admin,
      {
        preferredSupplierId: otherSupplier.data.supplier.id,
      }
    );

    check('Cross-shop supplier association rejected', response.status, 404);

    response = await request(
      'POST', '/products', admin,
      {
        name: 'Invalid supplier product',
        sellingPrice: 100,
        preferredSupplierId: otherSupplier.data.supplier.id,
      }
    );

    check('Cross-shop supplier product creation rejected', response.status, 404);

    console.log(`\nALL ${passed} SUPPLIER PURCHASE CHECKS PASSED`);
  } finally {
    await request(
      'DELETE', '/products/' + productId, admin
    );
  }
}

main().catch(error => {
  console.error(error);
  process.exitCode = 1;
});