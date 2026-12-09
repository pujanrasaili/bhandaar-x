const { z } = require('zod');

const money = z.number().min(0).max(99999999).transform((v) => Math.round(v * 100) / 100);

const fields = {
  preferredSupplierId: z.string().trim().min(1).max(100).nullable(),
  name: z.string().trim().min(1, 'Name is required').max(100),
  sku: z.string().trim().max(50),
  unit: z.string().trim().min(1).max(20),
  imageUrl: z.string().trim().url('Invalid image URL').max(500).nullable(),
  costPrice: money,
  sellingPrice: money,
  lowStockAlert: z.number().int().min(0).max(1000000),
};

const createProductSchema = z.object({
  name: fields.name,
  sku: fields.sku.optional(),
  unit: fields.unit.optional(),
  imageUrl: fields.imageUrl.optional(),
    preferredSupplierId: fields.preferredSupplierId.optional(),
  costPrice: fields.costPrice.optional(),
  sellingPrice: fields.sellingPrice.optional(),
  lowStockAlert: fields.lowStockAlert.optional(),
  openingStock: z.number().int().min(0).max(1000000).optional(),
});

const updateProductSchema = z
  .object({
    name: fields.name.optional(),
    sku: fields.sku.optional(),
    unit: fields.unit.optional(),
    imageUrl: fields.imageUrl.optional(),
    preferredSupplierId: fields.preferredSupplierId.optional(),
    costPrice: fields.costPrice.optional(),
    sellingPrice: fields.sellingPrice.optional(),
    lowStockAlert: fields.lowStockAlert.optional(),
  })
  .refine((o) => Object.keys(o).length > 0, { message: 'Provide at least one field to update' });

const listQuerySchema = z.object({
  search: z.string().trim().max(100).optional(),
  lowStock: z.enum(['true', 'false']).optional().transform((v) => v === 'true'),
  page: z.coerce.number().int().min(1).default(1),
  limit: z.coerce.number().int().min(1).max(100).default(50),
});

module.exports = { createProductSchema, updateProductSchema, listQuerySchema };