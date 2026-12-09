const prisma = require('../config/db');
const HttpError = require('../utils/httpError');
const { toPaisa } = require('../utils/money');
const { todayInNepal, nepalDayRange, nepalDateOf, lastNepalDays } = require('../utils/dates');
const { listSalesQuerySchema } = require('../validators/sale.validators');

const saleInclude = {
  items: { include: { product: { select: { name: true, unit: true } } } },
  user: { select: { fullName: true } },
};

// Allow-list again: cost prices never appear in sale responses
function toSaleDto(s) {
  return {
    id: s.id,
    clientRequestId: s.clientRequestId,
    customer: s.customer,
    customerId: s.customerId,
    subtotalAmount: (toPaisa(s.totalAmount) + toPaisa(s.discountAmount)) / 100,
    discountAmount: Number(s.discountAmount),
    discountRateBps: s.discountRateBps,
    discountPercent: s.discountRateBps == null
      ? null
      : s.discountRateBps / 100,
    paymentMethod: s.paymentMethod,
    totalAmount: Number(s.totalAmount),
    soldBy: s.user ? s.user.fullName : null,
    createdAt: s.createdAt,
    items: s.items.map((i) => ({
      productId: i.productId,
      name: i.product.name,
      unit: i.product.unit,
      quantity: i.quantity,
      unitPrice: Number(i.unitPrice),
      lineTotal: Number(i.lineTotal),
    })),
  };
}

function findByRequestId(shopId, clientRequestId) {
  return prisma.sale.findUnique({
    where: { shopId_clientRequestId: { shopId, clientRequestId } },
    include: saleInclude,
  });
}

// Staff only see their own sales; Admin sees the whole shop
function visibilityFilter(user) {
  return { shopId: user.shopId, ...(user.role === 'STAFF' && { userId: user.id }) };
}

function respondDuplicate(req, res, existing) {
  if (
    req.user.role === 'STAFF' &&
    existing.userId !== req.user.id
  ) {
    return res.status(404).json({
      error: 'Sale not found',
    });
  }

  return res.status(200).json({
    sale: toSaleDto(existing),
    duplicate: true,
  });
}

async function create(req, res, next) {
  const { shopId, id: userId } = req.user;
  const {
    clientRequestId,
    customer,
    customerId,
    discountAmount = 0,
    discountRateBps,
    paymentMethod,
    expectedTotal,
    items,
  } = req.body;

  try {
    // 1. Same request seen before? Return the original sale, change nothing.
    const existing = await findByRequestId(shopId, clientRequestId);
    if (existing) {
      return respondDuplicate(req, res, existing);
    }

    // 2. Everything below succeeds together or not at all.
    const saleId = await prisma.$transaction(
      async (tx) => {
        let customerName = customer || null;

        if (customerId) {
          const selectedCustomer = await tx.customer.findFirst({
            where: {
              id: customerId,
              shopId,
            },
            select: {
              id: true,
              name: true,
            },
          });

          if (!selectedCustomer) {
            throw new HttpError(404, 'Customer not found');
          }

          // Preserve the name at the time of sale.
          customerName = selectedCustomer.name;
        }

        const products = await tx.product.findMany({
          where: { id: { in: items.map((i) => i.productId) }, shopId, isActive: true },
          select: { id: true, name: true, sellingPrice: true, costPrice: true },
        });
        if (products.length !== items.length) {
          throw new HttpError(400, 'One or more products were not found');
        }
        const byId = new Map(products.map((p) => [p.id, p]));

        // Prices come from the database, never from the phone.
        // Work in paisa (whole numbers) so totals have no floating-point errors.
        const lines = items.map((i) => {
          const p = byId.get(i.productId);
          const unitPaisa = Math.round(Number(p.sellingPrice) * 100);
          return {
            productId: i.productId,
            quantity: i.quantity,
            name: p.name,
            unitPaisa,
            costPaisa: Math.round(Number(p.costPrice) * 100),
            linePaisa: unitPaisa * i.quantity,
          };
        });
        const subtotalPaisa = lines.reduce(
          (sum, line) => sum + line.linePaisa,
          0
        );

        if (
          !Number.isSafeInteger(subtotalPaisa) ||
          subtotalPaisa > 9_999_999_999
        ) {
          throw new HttpError(400, 'Sale subtotal is too large');
        }

        // 100 basis points = 1 percent.
        // Calculate using the server's product prices.
        const discountPaisa = discountRateBps === undefined
          ? toPaisa(discountAmount)
          : Math.round(
              subtotalPaisa * discountRateBps / 10000
            );

        if (
          !Number.isSafeInteger(discountPaisa) ||
          discountPaisa < 0 ||
          discountPaisa > subtotalPaisa
        ) {
          throw new HttpError(
            400,
            'Discount cannot exceed the sale subtotal'
          );
        }

        const totalPaisa = subtotalPaisa - discountPaisa;

        // Prevent confirmation using a stale client-side price.
        if (
          expectedTotal !== undefined &&
          toPaisa(expectedTotal) !== totalPaisa
        ) {
          throw new HttpError(
            409,
            'Sale total has changed. Please review current product prices.'
          );
        }

        // A positive sale must record how the money was received.
        if (totalPaisa > 0 && !paymentMethod) {
          throw new HttpError(
            400,
            'Select a payment method'
          );
        }

        const sale = await tx.sale.create({
          data: {
            shopId,
            userId,
            clientRequestId,
            customer: customerName,
            customerId: customerId || null,
            discountAmount: discountPaisa / 100,
            discountRateBps: discountRateBps ?? null,
            paymentMethod: totalPaisa > 0
              ? paymentMethod
              : null,
            totalAmount: totalPaisa / 100,
          },
        });

        // Same order every time, so two sales touching the same products
        // cannot wait on each other forever (deadlock).
        lines.sort((a, b) => a.productId.localeCompare(b.productId));

        for (const line of lines) {
          // One atomic statement: "take N, but only if at least N are left".
          // Checking first and updating later would let two phones sell the last unit.
          const result = await tx.product.updateMany({
            where: { id: line.productId, shopId, isActive: true, stockQty: { gte: line.quantity } },
            data: { stockQty: { decrement: line.quantity } },
          });
          if (result.count === 0) {
            throw new HttpError(400, `Not enough stock for ${line.name}`);
          }

          const { stockQty: quantityAfter } = await tx.product.findUnique({
            where: { id: line.productId },
            select: { stockQty: true },
          });

          await tx.saleItem.create({
            data: {
              saleId: sale.id,
              productId: line.productId,
              quantity: line.quantity,
              unitPrice: line.unitPaisa / 100,
              unitCost: line.costPaisa / 100,
              lineTotal: line.linePaisa / 100,
            },
          });

          await tx.stockMovement.create({
            data: {
              shopId,
              productId: line.productId,
              userId,
              saleId: sale.id,
              type: 'OUT',
              quantity: line.quantity,
              quantityBefore: quantityAfter + line.quantity,
              quantityAfter,
              note: 'Sale',
            },
          });
        }
        return sale.id;
      },
      { maxWait: 5000, timeout: 10000 }
    );

    const sale = await prisma.sale.findUnique({ where: { id: saleId }, include: saleInclude });
    res.status(201).json({ sale: toSaleDto(sale) });
  } catch (err) {
    // Two identical requests arrived at the same moment: the unique constraint
    // let only one through. Return the winner's sale to the other one.
    if (err.code === 'P2002') {
      const existing = await findByRequestId(shopId, clientRequestId).catch(() => null);
      if (existing) {
        return respondDuplicate(req, res, existing);
      }
    }
    next(err);
  }
}

async function list(req, res, next) {
  try {
    const q = listSalesQuerySchema.safeParse(req.query);
    if (!q.success) throw new HttpError(400, 'Invalid query parameters');
    const { from, to, page, limit } = q.data;

    const where = visibilityFilter(req.user);
    if (from || to) {
      where.createdAt = {};
      if (from) where.createdAt.gte = nepalDayRange(from).start;
      if (to) where.createdAt.lt = nepalDayRange(to).end;
    }

    const [rows, total] = await prisma.$transaction([
      prisma.sale.findMany({
        where,
        include: saleInclude,
        orderBy: { createdAt: 'desc' },
        skip: (page - 1) * limit,
        take: limit,
      }),
      prisma.sale.count({ where }),
    ]);

    res.status(200).json({ items: rows.map(toSaleDto), page, limit, total });
  } catch (err) {
    next(err);
  }
}

async function getOne(req, res, next) {
  try {
    const sale = await prisma.sale.findFirst({
      where: { id: req.params.id, ...visibilityFilter(req.user) },
      include: saleInclude,
    });
    if (!sale) throw new HttpError(404, 'Sale not found');
    res.status(200).json({ sale: toSaleDto(sale) });
  } catch (err) {
    next(err);
  }
}

// Admin dashboard: today's numbers (Nepal time)
async function summary(req, res, next) {
  try {
    const { shopId } = req.user;
    const date = todayInNepal();
    const { start, end } = nepalDayRange(date);
    const saleWhere = { shopId, createdAt: { gte: start, lt: end } };

    const [totals, soldItems, lowStockCount] = await Promise.all([
      prisma.sale.aggregate({ where: saleWhere, _sum: { totalAmount: true }, _count: { _all: true } }),
      prisma.saleItem.findMany({ where: { sale: saleWhere }, select: { quantity: true, unitCost: true } }),
      prisma.product.count({
        where: { shopId, isActive: true, stockQty: { lte: prisma.product.fields.lowStockAlert } },
      }),
    ]);

    const totalSales = Number(totals._sum.totalAmount ?? 0);
    const totalCost = soldItems.reduce((sum, i) => sum + Number(i.unitCost) * i.quantity, 0);

    res.status(200).json({
      date,
      totalSales,
      estimatedProfit: Math.round((totalSales - totalCost) * 100) / 100,
      saleCount: totals._count._all,
      itemsSold: soldItems.reduce((sum, i) => sum + i.quantity, 0),
      lowStockCount,
    });
  } catch (err) {
    next(err);
  }
}

// Admin dashboard chart: total sales per day for the last 7 days (Nepal time)
async function trend(req, res, next) {
  try {
    const { shopId } = req.user;
    const days = lastNepalDays(7);
    const start = nepalDayRange(days[0]).start;
    const end = nepalDayRange(days[days.length - 1]).end;

    const sales = await prisma.sale.findMany({
      where: { shopId, createdAt: { gte: start, lt: end } },
      select: { createdAt: true, totalAmount: true },
    });

    // Add up in paisa (whole numbers), grouped by Nepal calendar day
    const byDay = new Map(days.map((d) => [d, { paisa: 0, count: 0 }]));
    for (const s of sales) {
      const bucket = byDay.get(nepalDateOf(s.createdAt));
      if (!bucket) continue;
      bucket.paisa += toPaisa(s.totalAmount);
      bucket.count += 1;
    }

    res.status(200).json({
      days: days.map((d) => ({ date: d, total: byDay.get(d).paisa / 100, saleCount: byDay.get(d).count })),
    });
  } catch (err) {
    next(err);
  }
}

module.exports = { trend, create, list, getOne, summary };

