const { z } = require('zod');

const password = z
  .string()
  .min(8, 'Password must be at least 8 characters')
  .max(72, 'Password is too long'); // bcrypt only uses the first 72 bytes

const createUserSchema = z.object({
  username: z
    .string()
    .trim()
    .toLowerCase()
    .regex(/^[a-z0-9._-]{3,30}$/, 'Use 3-30 letters, numbers, dots, dashes or underscores'),
  fullName: z.string().trim().min(1, 'Name is required').max(100),
  password,
});

const updateUserSchema = z
  .object({
    fullName: z.string().trim().min(1).max(100).optional(),
    isActive: z.boolean().optional(),
  })
  .refine((o) => Object.keys(o).length > 0, { message: 'Provide at least one field to update' });

const resetPasswordSchema = z.object({ password });

module.exports = { createUserSchema, updateUserSchema, resetPasswordSchema };
