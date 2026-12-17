require('dotenv').config();

// Fail fast if the app is misconfigured
for (const key of ['DATABASE_URL', 'JWT_SECRET']) {
  if (!process.env[key]) {
    throw new Error(`Missing required environment variable: ${key}`);
  }
}
if (process.env.JWT_SECRET.length < 32) {
  throw new Error('JWT_SECRET must be at least 32 characters long');
}

const nodeEnv = process.env.NODE_ENV || 'development';

const registrationSetting = process.env.ALLOW_PUBLIC_REGISTRATION;

if (
  registrationSetting !== undefined &&
  !['true', 'false'].includes(registrationSetting)
) {
  throw new Error(
    'ALLOW_PUBLIC_REGISTRATION must be true or false'
  );
}

const allowPublicRegistration =
  registrationSetting === undefined
    ? nodeEnv !== 'production'
    : registrationSetting === 'true';

module.exports = {
  port: process.env.PORT || 5000,
  nodeEnv,
  allowPublicRegistration,
  jwtSecret: process.env.JWT_SECRET,
  jwtExpiresIn: process.env.JWT_EXPIRES_IN || '8h',
  // true only when hosted behind a proxy (Render, Railway...), so rate limits see real IPs
  trustProxy: process.env.TRUST_PROXY === 'true',
  // Mobile apps ignore CORS. Only list origins here if a web client is ever added.
  corsOrigins: (process.env.CORS_ORIGINS || '')
    .split(',')
    .map((s) => s.trim())
    .filter(Boolean),
};
