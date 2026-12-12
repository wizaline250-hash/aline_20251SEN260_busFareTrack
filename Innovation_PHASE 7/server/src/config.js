import 'dotenv/config';

function required(name) {
  const v = process.env[name];
  if (!v) throw new Error(`Missing environment variable ${name}. Copy .env.example to .env and fill it in.`);
  return v;
}

const schema = (process.env.DB_SCHEMA || 'ALINE_ADMIN').toUpperCase();
if (!/^[A-Z][A-Z0-9_$#]{0,29}$/.test(schema)) throw new Error('DB_SCHEMA is not a valid Oracle name.');

const testDate = (process.env.TEST_DATE || '').trim();
if (testDate && !/^\d{4}-\d{2}-\d{2}$/.test(testDate)) throw new Error('TEST_DATE must look like 2026-12-12.');

export const config = {
  port: Number(process.env.PORT || 3001),
  nodeEnv: process.env.NODE_ENV || 'development',
  clientOrigin: process.env.CLIENT_ORIGIN || 'http://localhost:5173',
  jwtSecret: (() => {
    const s = required('JWT_SECRET');
    if (s.length < 32) throw new Error('JWT_SECRET must be at least 32 characters.');
    return s;
  })(),
  db: {
    connectString: required('DB_CONNECT_STRING'),
    schema,
    admin: { user: required('DB_ADMIN_USER'), password: required('DB_ADMIN_PASSWORD') },
    emp: { user: required('DB_EMP_USER'), password: required('DB_EMP_PASSWORD') },
    testDate,
  },
};
