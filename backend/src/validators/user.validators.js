const { z } = require('zod');

// bcrypt supports passwords of up to 72 bytes.
const password = z
  .string()
  .min(8, 'Password must be at least 8 characters')
  .max(72, 'Password is too long')
  .refine(
    (value) => Buffer.byteLength(value, 'utf8') <= 72,
    { message: 'Password must not exceed 72 bytes' }
  );

// Validate staff account creation.
const createUserSchema = z.object({
  username: z
    .string()
    .trim()
    .toLowerCase()
    .regex(
      /^[a-z0-9._-]{3,30}$/,
      'Use 3-30 letters, numbers, dots, dashes or underscores'
    ),
  fullName: z.string()
    .trim()
    .min(1, 'Name is required')
    .max(100),
  password,
});

// Validate user information updates.
const updateUserSchema = z
  .object({
    fullName: z.string().trim().min(1).max(100).optional(),
    isActive: z.boolean().optional(),
  })
  .refine(
    (o) => Object.keys(o).length > 0,
    { message: 'Provide at least one field to update' }
  );

// Validate staff password reset.
const resetPasswordSchema = z.object({
  password,
});

module.exports = {
  createUserSchema,
  updateUserSchema,
  resetPasswordSchema,
};