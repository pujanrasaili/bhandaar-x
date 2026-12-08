const { z } = require('zod');
const { createUserSchema } = require('./user.validators');

// Existing login validation
const loginSchema = z.object({
  username: z.string().trim().toLowerCase().min(1, 'Username is required').max(50),
  password: z.string().min(1, 'Password is required').max(100),
});

// Shop owner registration validation
const registerShopSchema = createUserSchema.extend({
  shopName: z.string().trim().min(1, 'Business name is required').max(150),
  shopAddress: z.string().trim().max(250).optional(),
  shopPhone: z.string().trim().max(30).optional(),
  password: createUserSchema.shape.password.refine(
    (value) => Buffer.byteLength(value, 'utf8') <= 72,
    { message: 'Password is too long' }
  ),
}).strict();

module.exports = { loginSchema, registerShopSchema };