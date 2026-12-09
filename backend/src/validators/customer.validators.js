const { z } = require('zod');

const customerFields = {
  name: z.string().trim().min(1, 'Customer name is required').max(100),
  phone: z.string().trim().max(20),
  address: z.string().trim().max(200),
};

const createCustomerSchema = z.object({
  name: customerFields.name,
  phone: customerFields.phone.optional(),
  address: customerFields.address.optional(),
}).strict();

const updateCustomerSchema = z.object({
  name: customerFields.name.optional(),
  phone: customerFields.phone.optional(),
  address: customerFields.address.optional(),
}).strict().refine(
  (data) => Object.keys(data).length > 0,
  { message: 'Provide at least one field to update' }
);

const paginationFields = {
  page: z.coerce.number().int().min(1).max(100000).default(1),
  limit: z.coerce.number().int().min(1).max(100).default(50),
};

const listCustomersQuerySchema = z.object({
  search: z.string().trim().max(100).optional(),
  ...paginationFields,
}).strict();

const customerSalesQuerySchema = z.object(
  paginationFields
).strict();

module.exports = {
  createCustomerSchema,
  updateCustomerSchema,
  listCustomersQuerySchema,
  customerSalesQuerySchema,
};