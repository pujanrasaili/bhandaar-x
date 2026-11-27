const { z } = require('zod');

const loginSchema = z.object({
  username: z.string().trim().toLowerCase().min(1, 'Username is required').max(50),
  password: z.string().min(1, 'Password is required').max(100),
});

module.exports = { loginSchema };