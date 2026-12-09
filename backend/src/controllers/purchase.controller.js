const prisma = require('../config/db');
const HttpError = require('../utils/httpError');
const { toPaisa } = require('../utils/money');
const { lockSupplier } = require('../utils/balances');
const { listPurchasesQuerySchema } = require('../validators/purchase.validators');

const purchaseInclude = {
  supplier: { select: { name: true } },
  user: { select: { fullName: true } },
  items: { include: { product: { select: { name: true, unit: true } } } },
};

function toPurchaseDto(p) {
  const total = toPaisa(p.totalAmount);
  const paid = toPaisa(p.paidAmount);
  return {
    id: p.id,
    clientRequestId: p.clientRequestId,
    supplierId: p.supplierId,
    supplierName: p.supplier.name,
    totalAmount: total / 100,
    paidAmount: paid / 100,
    paymentMethod: p.paymentMethod ?? null,
    dueAmount: (total - paid) / 100,
    recordedBy: p.user ? p.user.fullName : null,
    createdAt: p.createdAt,
    items: p.items.map((i) => ({
      productId: i.productId,
      name: i.product.name,
      unit: i.product.unit,
      quantity: i.quantity,
      unitCost: Number(i.unitCost),
      lineTotal: Number(i.lineTotal),
    })),
  };
}

const findByRequestId = (shopId, clientRequestId) =>
  prisma.purchase.findUnique({
    where: { shopId_clientRequestId: { shopId, clientRequestId } },
    include: purchaseInclude,
  });

async function create(req, res, next) {
  const { shopId, id: userId } = req.user;
  const {
    clientRequestId,
    supplierId,
    paidAmount = 0,
    paymentMethod,
    items,
  } = req.body;

  try {
    const existing = await findByRequestId(shopId, clientRequestId);
    if (existing) return res.status(200).json({ purchase: toPurchaseDto(existing), duplicate: true });

    const purchaseId = await prisma.$transaction(
      async (tx) => {
        if (!(await lockSupplier(tx, shopId, supplierId))) {
          throw new HttpError(404, 'Supplier not found');
        }

        const products = await tx.product.findMany({
          where: { id: { in: items.map((i) => i.productId) }, shopId, isActive: true },
          select: { id: true },
        });
        if (products.length !== items.length) throw new HttpError(400, 'One or more products were not found');

        const lines = items.map((i) => {
          const unitPaisa = toPaisa(i.unitCost);
          return { productId: i.productId, quantity: i.quantity, unitPaisa, linePaisa: unitPaisa * i.quantity };
        });
        const totalPaisa = lines.reduce((sum, l) => sum + l.linePaisa, 0);
        const paidPaisa = toPaisa(paidAmount);
        if (totalPaisa > 9_999_999_999) throw new HttpError(400, 'Purchase total is too large');
        if (paidPaisa > totalPaisa) {
          throw new HttpError(
            400,
            'Paid amount cannot be more than the total'
          );
        }

        if (paidPaisa > 0 && !paymentMethod) {
          throw new HttpError(
            400,
            'Select a payment method'
          );
        }

        if (paidPaisa === 0 && paymentMethod !== undefined) {
          throw new HttpError(
            400,
            'Payment method is not required for an unpaid purchase'
          );
        }

        const purchase = await tx.purchase.create({
          data: {
            shopId,
            supplierId,
            userId,
            clientRequestId,
            totalAmount: totalPaisa / 100,
            paidAmount: paidPaisa / 100,
            paymentMethod: paidPaisa > 0
              ? paymentMethod
              : null,
          },
        });

        lines.sort((a, b) => a.productId.localeCompare(b.productId));

        for (const line of lines) {
          const updated = await tx.product.update({
            where: { id: line.productId },
            data: {
              stockQty: { increment: line.quantity },
              costPrice: line.unitPaisa / 100,
            },
            select: { stockQty: true },
          });

          await tx.purchaseItem.create({
            data: {
              purchaseId: purchase.id,
              productId: line.productId,
              quantity: line.quantity,
              unitCost: line.unitPaisa / 100,
              lineTotal: line.linePaisa / 100,
            },
          });

          await tx.stockMovement.create({
            data: {
              shopId,
              productId: line.productId,
              userId,
              purchaseId: purchase.id,
              type: 'IN',
              quantity: line.quantity,
              quantityBefore: updated.stockQty - line.quantity,
              quantityAfter: updated.stockQty,
              note: 'Purchase',
            },
          });
        }
        return purchase.id;
      },
      { maxWait: 5000, timeout: 10000 }
    );

    const purchase = await prisma.purchase.findUnique({ where: { id: purchaseId }, include: purchaseInclude });
    res.status(201).json({ purchase: toPurchaseDto(purchase) });
  } catch (err) {
    if (err.code === 'P2002') {
      const existing = await findByRequestId(shopId, clientRequestId).catch(() => null);
      if (existing) return res.status(200).json({ purchase: toPurchaseDto(existing), duplicate: true });
    }
    next(err);
  }
}

async function list(req, res, next) {
  try {
    const q = listPurchasesQuerySchema.safeParse(req.query);
    if (!q.success) throw new HttpError(400, 'Invalid query parameters');
    const { supplierId, page, limit } = q.data;
    const where = { shopId: req.user.shopId, ...(supplierId && { supplierId }) };

    const [rows, total] = await prisma.$transaction([
      prisma.purchase.findMany({
        where,
        include: purchaseInclude,
        orderBy: { createdAt: 'desc' },
        skip: (page - 1) * limit,
        take: limit,
      }),
      prisma.purchase.count({ where }),
    ]);
    res.status(200).json({ items: rows.map(toPurchaseDto), page, limit, total });
  } catch (err) {
    next(err);
  }
}

async function getOne(req, res, next) {
  try {
    const purchase = await prisma.purchase.findFirst({
      where: { id: req.params.id, shopId: req.user.shopId },
      include: purchaseInclude,
    });
    if (!purchase) throw new HttpError(404, 'Purchase not found');
    res.status(200).json({ purchase: toPurchaseDto(purchase) });
  } catch (err) {
    next(err);
  }
}

module.exports = { create, list, getOne };
