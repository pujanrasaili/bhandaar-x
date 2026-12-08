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

// Authenticated password change validation
const changePasswordSchema = z.object({
  currentPassword: z.string()
    .min(1, 'Current password is required')
    .max(100),

  newPassword: z.string()
    .min(8, 'Password must be at least 8 characters')
    .refine(
      (value) => Buffer.byteLength(value, 'utf8') <= 72,
      { message: 'Password must not exceed 72 bytes' }
    ),
}).strict().refine(
  (data) => data.currentPassword !== data.newPassword,
  {
    message: 'New password must be different from the current password',
    path: ['newPassword'],
  }
);

module.exports = {
  loginSchema,
  registerShopSchema,
  changePasswordSchema,
};