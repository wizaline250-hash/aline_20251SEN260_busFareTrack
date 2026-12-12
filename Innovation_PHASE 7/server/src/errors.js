import { ZodError } from 'zod';

export class HttpError extends Error {
  constructor(status, message) {
    super(message);
    this.status = status;
  }
}

/** Wrap async route handlers so rejected promises reach the error middleware. */
export const ah = (fn) => (req, res, next) => Promise.resolve(fn(req, res, next)).catch(next);

const FRIENDLY_UNIQUE = {
  UQ_VEHICLES_PLATE_NUMBER: 'A vehicle with this plate number already exists.',
  UQ_APP_USERS_EMAIL: 'This email is already registered.',
  PK_FARE_ATTRIBUTES: 'This fare id already exists.',
};

/** Turn an Oracle error into { status, message } or null when it is not an Oracle error. */
export function mapOracleError(err) {
  const text = String(err?.message || '');
  const m = text.match(/ORA-(\d{5}):\s*([^\n]*)/);
  if (!m) return null;
  const code = Number(m[1]);
  const detail = m[2].trim();

  // Business rules raised by our PL/SQL (RAISE_APPLICATION_ERROR -20000 .. -20999)
  if (code === 20100 || code === 20101) return { status: 403, message: detail };      // weekday / holiday rule
  if (code === 20110) return { status: 403, message: detail };                         // test mode off
  if (code >= 20000 && code <= 20999) return { status: 422, message: detail };
  if (code === 1) {
    const hit = Object.keys(FRIENDLY_UNIQUE).find((k) => text.toUpperCase().includes(k));
    return { status: 409, message: hit ? FRIENDLY_UNIQUE[hit] : 'This value already exists.' };
  }
  if (code === 2292) return { status: 409, message: 'Cannot delete: other records still depend on this one.' };
  if (code === 2291) return { status: 400, message: 'A related record does not exist (check the selected values).' };
  if (code === 2290) return { status: 400, message: 'A value breaks a data rule (for example a negative amount).' };
  if (code === 1400) return { status: 400, message: 'A required value is missing.' };
  if (code === 1031 || code === 942) return { status: 403, message: 'Your database account has no permission for this action.' };
  if (code === 1722 || code === 1861 || code === 1858) return { status: 400, message: 'A number or date has the wrong format.' };
  if (code === 12514 || code === 12541 || code === 1017 || code === 28000) return { status: 503, message: 'The database is not reachable. Check the connection settings.' };
  return null;
}

// eslint-disable-next-line no-unused-vars
export function errorHandler(err, req, res, next) {
  if (err instanceof HttpError) return res.status(err.status).json({ error: err.message });
  if (err instanceof ZodError) {
    return res.status(400).json({
      error: 'Please correct the highlighted fields.',
      fields: Object.fromEntries(err.issues.map((i) => [i.path.join('.') || '_', i.message])),
    });
  }
  if (err?.type === 'entity.parse.failed') return res.status(400).json({ error: 'Invalid JSON body.' });
  const mapped = mapOracleError(err);
  if (mapped) return res.status(mapped.status).json({ error: mapped.message });
  console.error('Unexpected error:', err);
  return res.status(500).json({ error: 'Something went wrong on the server.' });
}
