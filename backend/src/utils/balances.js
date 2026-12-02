const { toPaisa } = require('./money');

// What the shop owes each supplier, in paisa:
// purchase totals - amount paid at purchase time - later payments.
// Calculated from the records each time, so it can never drift out of step.
async function balancesFor(db, shopId, supplierIds) {
  const where = { shopId, supplierId: { in: supplierIds } };
  const [purchases, payments] = await Promise.all([
    db.purchase.groupBy({ by: ['supplierId'], where, _sum: { totalAmount: true, paidAmount: true } }),
    db.supplierPayment.groupBy({ by: ['supplierId'], where, _sum: { amount: true } }),
  ]);

  const balances = new Map(supplierIds.map((id) => [id, 0]));
  for (const p of purchases) {
    balances.set(
      p.supplierId,
      balances.get(p.supplierId) + toPaisa(p._sum.totalAmount) - toPaisa(p._sum.paidAmount)
    );
  }
  for (const p of payments) {
    balances.set(p.supplierId, balances.get(p.supplierId) - toPaisa(p._sum.amount));
  }
  return balances;
}

// Locks the supplier row until the transaction ends, so two payments or
// purchases for the same supplier are processed one after the other.
// Returns false if the supplier does not exist in this shop.
async function lockSupplier(tx, shopId, supplierId) {
  const rows = await tx.$queryRaw`
    SELECT id FROM "Supplier" WHERE id = ${supplierId} AND shop_id = ${shopId} FOR UPDATE`;
  return rows.length > 0;
}

module.exports = { balancesFor, lockSupplier };
