const { z } = require('zod');

const money = (min) =>
  z
    .number()
    .min(min)
    .max(99999999)
    .refine((v) => Math.abs(v * 100 - Math.round(v * 100)) < 1e-6, 'At most 2 decimal places');

const createPurchaseSchema = z
  .object({
    clientRequestId: z.string().trim().min(8).max(100),
    supplierId: z.string().min(1).max(100),
    paidAmount: money(0).optional(),
    paymentMethod: z.enum([
      'CASH',
      'BANK_TRANSFER',
      'ESEWA',
      'KHALTI',
      'OTHER',
    ]).optional(),
    items: z
      .array(
        z.object({
          productId: z.string().min(1).max(100),
          quantity: z.number().int().min(1).max(1000000),
          unitCost: money(0),
        })
      )
      .min(1, 'Add at least one item')
      .max(100),
  })
  .refine((d) => new Set(d.items.map((i) => i.productId)).size === d.items.length, {
    message: 'Each product can appear only once',
    path: ['items'],
  });

const listPurchasesQuerySchema = z.object({
  supplierId: z.string().max(100).optional(),
  page: z.coerce.number().int().min(1).default(1),
  limit: z.coerce.number().int().min(1).max(100).default(50),
});

module.exports = { createPurchaseSchema, listPurchasesQuerySchema };
