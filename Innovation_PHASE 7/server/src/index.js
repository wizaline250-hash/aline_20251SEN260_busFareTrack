import express from 'express';
import helmet from 'helmet';
import cors from 'cors';
import cookieParser from 'cookie-parser';
import rateLimit from 'express-rate-limit';
import { config } from './config.js';
import { initPools, closePools, query } from './db.js';
import { errorHandler, HttpError } from './errors.js';
import { requireAuth, requireRole } from './auth.js';
import authRoutes from './routes/auth.js';
import vehicleRoutes from './routes/vehicles.js';
import alertRoutes from './routes/alerts.js';
import fareRoutes from './routes/fares.js';
import lookupRoutes from './routes/lookups.js';
import dashboardRoutes from './routes/dashboard.js';
import auditRoutes from './routes/audit.js';

const app = express();
app.disable('x-powered-by');
app.use(helmet());
app.use(cors({ origin: config.clientOrigin, credentials: true }));
app.use(express.json({ limit: '50kb' }));
app.use(cookieParser());

app.get('/api/health', async (req, res) => {
  try { await query('admin', 'SELECT 1 AS ok FROM dual'); res.json({ status: 'ok' }); }
  catch { res.status(503).json({ status: 'database unreachable' }); }
});

// brute-force protection on sign-in / sign-up
app.use('/api/auth', rateLimit({ windowMs: 15 * 60 * 1000, limit: 30, standardHeaders: true, legacyHeaders: false,
  message: { error: 'Too many attempts. Please wait a few minutes.' } }), authRoutes);

app.use('/api/vehicles', requireAuth, vehicleRoutes);
app.use('/api/alerts', requireAuth, alertRoutes);
app.use('/api/lookups', requireAuth, lookupRoutes);
app.use('/api/dashboard', requireAuth, dashboardRoutes);
app.use('/api/fares', requireAuth, requireRole('ADMIN'), fareRoutes);
app.use('/api/audit', requireAuth, requireRole('ADMIN'), auditRoutes);

app.use('/api', (req, res, next) => next(new HttpError(404, 'Not found.')));
app.use(errorHandler);

async function start() {
  await initPools();
  const server = app.listen(config.port, () => {
    console.log(`busFareTrack API on http://localhost:${config.port}  (schema ${config.db.schema}${config.db.testDate ? `, test date ${config.db.testDate}` : ''})`);
  });
  const stop = async () => { server.close(); await closePools(); process.exit(0); };
  process.on('SIGINT', stop);
  process.on('SIGTERM', stop);
}

start().catch((e) => {
  console.error('Could not start the API:', e.message);
  console.error('Check the DB_* values in server/.env, that the PDB is open, and that both Oracle users exist.');
  process.exit(1);
});
