const prisma = require('../config/db');
const HttpError = require('../utils/httpError');
const { toPaisa } = require('../utils/money');
const { balancesFor, lockSupplier } = require('../utils/balances');

const toSupplierDto = (s, balancePaisa) => ({
  id: s.id,
  name: s.name,
  phone: s.phone,
  address: s.address,
  balance: balancePaisa / 100,
  createdAt: s.createdAt,
});

const toPaymentDto = (p) => ({
  id: p.id,
  supplierId: p.supplierId,
  amount: Number(p.amount),
  method: p.method,
  note: p.note,
  createdAt: p.createdAt,
});

async function findOwnSupplier(req) {
  const supplier = await prisma.supplier.findFirst({
    where: { id: req.params.id, shopId: req.user.shopId },
  });
  if (!supplier) throw new HttpError(404, 'Supplier not found');
  return supplier;
}

async function list(req, res, next) {
  try {
    const { shopId } = req.user;
    const search = String(req.query.search ?? '').trim().slice(0, 100);

    const suppliers = await prisma.supplier.findMany({
      where: { shopId, ...(search && { name: { contains: search, mode: 'insensitive' } }) },
      orderBy: { name: 'asc' },
      take: 200,
    });
    const balances = await balancesFor(prisma, shopId, suppliers.map((s) => s.id));

    res.status(200).json({ items: suppliers.map((s) => toSupplierDto(s, balances.get(s.id))) });
  } catch (err) {
    next(err);
  }
}

async function create(req, res, next) {
  try {
    const { name, phone, address } = req.body;
    const supplier = await prisma.supplier.create({
      data: { shopId: req.user.shopId, name, phone: phone || null, address: address || null },
    });
    res.status(201).json({ supplier: toSupplierDto(supplier, 0) });
  } catch (err) {
    next(err);
  }
}

async function getOne(req, res, next) {
  try {
    const { shopId } = req.user;
    const supplier = await findOwnSupplier(req);

    const [purchases, payments, balances] = await Promise.all([
      prisma.purchase.findMany({
        where: { shopId, supplierId: supplier.id },
        orderBy: { createdAt: 'desc' },
        take: 50,
      }),
      prisma.supplierPayment.findMany({
        where: { shopId, supplierId: supplier.id },
        orderBy: { createdAt: 'desc' },
        take: 50,
      }),
      balancesFor(prisma, shopId, [supplier.id]),
    ]);

    const ledger = [
      ...purchases.map((p) => ({
        type: 'PURCHASE',
        id: p.id,
        date: p.createdAt,
        amount: Number(p.totalAmount),
        paidNow: Number(p.paidAmount),
        method: p.paymentMethod ?? null,
      })),
      ...payments.map((p) => ({
        type: 'PAYMENT',
        id: p.id,
        date: p.createdAt,
        amount: Number(p.amount),
        method: p.method,
        note: p.note,
      })),
    ]
      .sort((a, b) => b.date - a.date)
      .slice(0, 50);

    res.status(200).json({ supplier: toSupplierDto(supplier, balances.get(supplier.id)), ledger });
  } catch (err) {
    next(err);
  }
}

async function update(req, res, next) {
  try {
    const { shopId } = req.user;
    const supplier = await findOwnSupplier(req);
    const { name, phone, address } = req.body;

    const updated = await prisma.supplier.update({
      where: { id: supplier.id },
      data: {
        name,
        phone: phone === undefined ? undefined : phone || null,
        address: address === undefined ? undefined : address || null,
      },
    });
    const balances = await balancesFor(prisma, shopId, [updated.id]);
    res.status(200).json({ supplier: toSupplierDto(updated, balances.get(updated.id)) });
  } catch (err) {
    next(err);
  }
}

async function addPayment(req, res, next) {
  const { shopId, id: userId } = req.user;
  const supplierId = req.params.id;
  const { clientRequestId, amount, method, note } = req.body;

  const findExisting = () =>
    prisma.supplierPayment.findUnique({
      where: { shopId_clientRequestId: { shopId, clientRequestId } },
    });

  try {
    const existing = await findExisting();
    if (existing) return res.status(200).json({ payment: toPaymentDto(existing), duplicate: true });

    const payment = await prisma.$transaction(async (tx) => {
      if (!(await lockSupplier(tx, shopId, supplierId))) {
        throw new HttpError(404, 'Supplier not found');
      }
      const balance = (await balancesFor(tx, shopId, [supplierId])).get(supplierId);
      const amountPaisa = toPaisa(amount);
      if (amountPaisa > balance) {
        throw new HttpError(400, `Payment is more than the amount due (Rs. ${balance / 100})`);
      }
      return tx.supplierPayment.create({
        data: { shopId, supplierId, userId, clientRequestId, amount: amountPaisa / 100, method, note: note || null },
      });
    });

    res.status(201).json({ payment: toPaymentDto(payment) });
  } catch (err) {
    if (err.code === 'P2002') {
      const existing = await findExisting().catch(() => null);
      if (existing) return res.status(200).json({ payment: toPaymentDto(existing), duplicate: true });
    }
    next(err);
  }
}

module.exports = { list, create, getOne, update, addPayment };
