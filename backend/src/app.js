const express = require('express');
const cors = require('cors');
const helmet = require('helmet');
const morgan = require('morgan');
const rateLimit = require('express-rate-limit');

const { nodeEnv, trustProxy, corsOrigins } = require('./config/env');
const HttpError = require('./utils/httpError');
const healthRoutes = require('./routes/health.routes');
const authRoutes = require('./routes/auth.routes');
const productRoutes = require('./routes/product.routes');
const saleRoutes = require('./routes/sale.routes');
const supplierRoutes = require('./routes/supplier.routes');
const customerRoutes = require('./routes/customer.routes');
const purchaseRoutes = require('./routes/purchase.routes');
const userRoutes = require('./routes/user.routes');

const app = express();

if (trustProxy) app.set('trust proxy', 1);

app.use(helmet());
app.use(cors({ origin: corsOrigins.length > 0 ? corsOrigins : false }));
app.use(express.json({ limit: '100kb' })); // our biggest request is a cart, far below this
app.use(morgan(nodeEnv === 'production' ? 'combined' : 'dev'));

// Broad safety net for the whole API. Login has its own, stricter limit.
app.use(
  '/api',
  rateLimit({
    windowMs: 60 * 1000,
    limit: 300,
    standardHeaders: true,
    legacyHeaders: false,
    message: { error: 'Too many requests. Please slow down.' },
  })
);

app.use('/api', healthRoutes);
app.use('/api/auth', authRoutes);
app.use('/api/products', productRoutes);
app.use('/api/sales', saleRoutes);
app.use('/api/suppliers', supplierRoutes);
app.use('/api/customers', customerRoutes);
app.use('/api/purchases', purchaseRoutes);
app.use('/api/users', userRoutes);

app.use((req, res) => res.status(404).json({ error: 'Route not found' }));

app.use((err, req, res, next) => {
  if (err.type === 'entity.parse.failed') return res.status(400).json({ error: 'Invalid JSON in request body' });
  if (err.type === 'entity.too.large') return res.status(413).json({ error: 'Request body is too large' });
  if (err.code === 'P2002') return res.status(409).json({ error: 'A record with this value already exists' });
  if (err.code === 'P2025') return res.status(404).json({ error: 'Record not found' });
  if (err.code === 'P2004') return res.status(400).json({ error: 'The data breaks a database rule (for example, negative stock)' });

  // Only errors we threw on purpose (HttpError) may show their message to the client
  if (err instanceof HttpError) return res.status(err.status).json({ error: err.message });

  console.error(err);
  res.status(500).json({ error: 'Internal server error' });
});

module.exports = app;
