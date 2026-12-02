const { z } = require('zod');

const amount = z
  .number()
  .positive('Amount must be more than zero')
  .max(99999999)
  .refine((v) => Math.abs(v * 100 - Math.round(v * 100)) < 1e-6, 'At most 2 decimal places');

const supplierFields = {
  name: z.string().trim().min(1, 'Supplier name is required').max(100),
  phone: z.string().trim().max(20),
  address: z.string().trim().max(200),
};

const createSupplierSchema = z.object({
  name: supplierFields.name,
  phone: supplierFields.phone.optional(),
  address: supplierFields.address.optional(),
});

const updateSupplierSchema = z
  .object({
    name: supplierFields.name.optional(),
    phone: supplierFields.phone.optional(),
    address: supplierFields.address.optional(),
  })
  .refine((o) => Object.keys(o).length > 0, { message: 'Provide at least one field to update' });

const paymentSchema = z.object({
  clientRequestId: z.string().trim().min(8).max(100),
  amount,
  method: z.enum(['CASH', 'BANK_TRANSFER', 'ESEWA', 'KHALTI', 'OTHER']).default('CASH'),
  note: z.string().trim().max(200).optional(),
});

module.exports = { createSupplierSchema, updateSupplierSchema, paymentSchema };
