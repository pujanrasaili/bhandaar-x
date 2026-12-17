const crypto = require('crypto');
const prisma = require('../config/db');
const HttpError = require('../utils/httpError');
const { listQuerySchema } = require('../validators/product.validators');

// Explicit allow-list: costPrice is only included for Admin
function toProductDto(p, role) {
  const dto = {
    id: p.id,
    name: p.name,
    sku: p.sku,
    unit: p.unit,
    imageUrl: p.imageUrl ?? null,
    sellingPrice: Number(p.sellingPrice),
    stockQty: p.stockQty,
    lowStockAlert: p.lowStockAlert,
    isLowStock: p.stockQty <= p.lowStockAlert,
    isActive: p.isActive,
    createdAt: p.createdAt,
    updatedAt: p.updatedAt,
  };
  if (role === 'ADMIN') {
    dto.costPrice = Number(p.costPrice);
    dto.preferredSupplierId = p.preferredSupplierId ?? null;
  }
  return dto;
}

// Signed upload params so CLOUDINARY_API_SECRET never leaves the server
function uploadSignature(req, res, next) {
  try {
    const cloudName = process.env.CLOUDINARY_CLOUD_NAME;
    const apiKey = process.env.CLOUDINARY_API_KEY;
    const apiSecret = process.env.CLOUDINARY_API_SECRET;
    if (!cloudName || !apiKey || !apiSecret) {
      throw new HttpError(503, 'Cloudinary upload is not configured on the server');
    }

    const timestamp = Math.round(Date.now() / 1000);
    const folder = `bhandaarx/${req.user.shopId}`;
    const toSign = `folder=${folder}&timestamp=${timestamp}${apiSecret}`;
    const signature = crypto.createHash('sha256').update(toSign).digest('hex');

    res.status(200).json({ cloudName, apiKey, timestamp, folder, signature });
  } catch (err) {
    next(err);
  }
}

async function validatePreferredSupplier(db, shopId, supplierId) {
  if (supplierId === undefined || supplierId === null) return;

  const supplier = await db.supplier.findFirst({
    where: {
      id: supplierId,
      shopId,
    },
    select: { id: true },
  });

  if (!supplier) {
    throw new HttpError(404, 'Supplier not found');
  }
}

async function findOwnProduct(req) {
  const product = await prisma.product.findFirst({
    where: { id: req.params.id, shopId: req.user.shopId, isActive: true },
  });
  if (!product) throw new HttpError(404, 'Product not found');
  return product;
}

async function list(req, res, next) {
  try {
    const q = listQuerySchema.safeParse(req.query);
    if (!q.success) throw new HttpError(400, 'Invalid query parameters');
    const { search, lowStock, page, limit } = q.data;

    const where = {
      shopId: req.user.shopId,
      isActive: true,
      ...(search && {
        OR: [
          { name: { contains: search, mode: 'insensitive' } },
          { sku: { contains: search, mode: 'insensitive' } },
        ],
      }),
      ...(lowStock && { stockQty: { lte: prisma.product.fields.lowStockAlert } }),
    };

    const [items, total] = await prisma.$transaction([
      prisma.product.findMany({
        where,
        orderBy: { name: 'asc' },
        skip: (page - 1) * limit,
        take: limit,
      }),
      prisma.product.count({ where }),
    ]);

    res.status(200).json({
      items: items.map((p) => toProductDto(p, req.user.role)),
      page,
      limit,
      total,
    });
  } catch (err) {
    next(err);
  }
}

async function getOne(req, res, next) {
  try {
    const product = await findOwnProduct(req);
    res.status(200).json({ product: toProductDto(product, req.user.role) });
  } catch (err) {
    next(err);
  }
}

async function create(req, res, next) {
  try {
    const d = req.body;
    const { shopId, id: userId } = req.user;

    const product = await prisma.$transaction(async (tx) => {
      await validatePreferredSupplier(
        tx,
        shopId,
        d.preferredSupplierId
      );
      const created = await tx.product.create({
        data: {
          shopId,
          name: d.name,
          sku: d.sku || null,
          unit: d.unit ?? 'pcs',
          imageUrl: d.imageUrl ?? null,
          preferredSupplierId: d.preferredSupplierId ?? null,
          costPrice: d.costPrice ?? 0,
          sellingPrice: d.sellingPrice ?? 0,
          stockQty: d.openingStock ?? 0,
          lowStockAlert: d.lowStockAlert ?? 5,
        },
      });

      if (created.stockQty > 0) {
        await tx.stockMovement.create({
          data: {
            shopId,
            productId: created.id,
            userId,
            type: 'IN',
            quantity: created.stockQty,
            quantityBefore: 0,
            quantityAfter: created.stockQty,
            note: 'Opening stock',
          },
        });
      }
      return created;
    });

    res.status(201).json({ product: toProductDto(product, req.user.role) });
  } catch (err) {
    next(err);
  }
}

async function update(req, res, next) {
  try {
    await findOwnProduct(req);
    const d = req.body;

    await validatePreferredSupplier(
      prisma,
      req.user.shopId,
      d.preferredSupplierId
    );

    const product = await prisma.product.update({
      where: { id: req.params.id },
      data: {
        name: d.name,
        sku: d.sku === undefined ? undefined : d.sku || null,
        unit: d.unit,
        imageUrl: d.imageUrl,
        preferredSupplierId: d.preferredSupplierId,
        costPrice: d.costPrice,
        sellingPrice: d.sellingPrice,
        lowStockAlert: d.lowStockAlert,
      },
    });

    res.status(200).json({ product: toProductDto(product, req.user.role) });
  } catch (err) {
    next(err);
  }
}

async function remove(req, res, next) {
  try {
    await findOwnProduct(req);
    await prisma.product.update({
      where: { id: req.params.id },
      data: { isActive: false },
    });
    res.status(204).send();
  } catch (err) {
    next(err);
  }
}

async function movements(req, res, next) {
  try {
    await findOwnProduct(req);
    const q = listQuerySchema.safeParse(req.query);
    if (!q.success) throw new HttpError(400, 'Invalid query parameters');
    const { page, limit } = q.data;
    const where = { shopId: req.user.shopId, productId: req.params.id };

    const [rows, total] = await prisma.$transaction([
      prisma.stockMovement.findMany({
        where,
        orderBy: { createdAt: 'desc' },
        skip: (page - 1) * limit,
        take: limit,
        include: { user: { select: { fullName: true } } },
      }),
      prisma.stockMovement.count({ where }),
    ]);

    res.status(200).json({
      items: rows.map((m) => ({
        id: m.id,
        type: m.type,
        quantity: m.quantity,
        quantityBefore: m.quantityBefore,
        quantityAfter: m.quantityAfter,
        note: m.note,
        saleId: m.saleId,
        purchaseId: m.purchaseId,
        by: m.user ? m.user.fullName : null,
        createdAt: m.createdAt,
      })),
      page,
      limit,
      total,
    });
  } catch (err) {
    next(err);
  }
}

module.exports = { list, getOne, create, update, remove, movements, uploadSignature };