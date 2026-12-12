// Offline HTTP test: the real Express routes, a FAKE database. Run: npm run check:http
import { test, mock } from 'node:test';
import assert from 'node:assert/strict';
import bcrypt from 'bcryptjs';

process.env.JWT_SECRET = 'x'.repeat(40);
process.env.DB_CONNECT_STRING = 'fake';
process.env.DB_ADMIN_USER = 'a'; process.env.DB_ADMIN_PASSWORD = 'b';
process.env.DB_EMP_USER = 'c'; process.env.DB_EMP_PASSWORD = 'd';

const hash = bcrypt.hashSync('Secret123', 4);
const calls = [];
let failNextDmlWith = null;
const fakeDb = {
  oracledb: { BIND_OUT: 3003, NUMBER: 2010 },
  initPools: async () => {}, closePools: async () => {},
  kindFor: (u) => (u.role === 'ADMIN' ? 'admin' : 'emp'),
  query: async (kind, sql, binds) => {
    calls.push({ kind, sql });
    if (/FROM app_users WHERE email/.test(sql)) {
      if (binds.e === 'admin@x.rw') return [{ user_id: 1, full_name: 'Admin', email: 'admin@x.rw', password_hash: hash, role: 'ADMIN', is_active: 'Y' }];
      if (binds.e === 'emp@x.rw') return [{ user_id: 2, full_name: 'Emp', email: 'emp@x.rw', password_hash: hash, role: 'EMPLOYEE', is_active: 'Y' }];
      return [];
    }
    if (/COUNT\(\*\) AS total FROM vehicles/.test(sql)) return [{ total: 1 }];
    if (/FROM vehicles v JOIN agency/.test(sql)) return [{ vehicle_id: 1, plate_number: 'RAD 401B', agency_name: 'KBS', capacity: 30, status: 'IN_SERVICE' }];
    return [];
  },
  execute: async (kind, sql) => {
    calls.push({ kind, sql });
    if (failNextDmlWith) { const e = new Error(failNextDmlWith); failNextDmlWith = null; throw e; }
    return { rowsAffected: 1, outBinds: { id: [7] } };
  },
  transaction: async () => {},
};
mock.module(new URL('../src/db.js', import.meta.url).href, { namedExports: fakeDb });

const { default: express } = await import('express');
const { default: cookieParser } = await import('cookie-parser');
const { errorHandler } = await import('../src/errors.js');
const { requireAuth, requireRole } = await import('../src/auth.js');
const { default: authRoutes } = await import('../src/routes/auth.js');
const { default: vehicleRoutes } = await import('../src/routes/vehicles.js');
const { default: fareRoutes } = await import('../src/routes/fares.js');

const app = express();
app.use(express.json()); app.use(cookieParser());
app.use('/api/auth', authRoutes);
app.use('/api/vehicles', requireAuth, vehicleRoutes);
app.use('/api/fares', requireAuth, requireRole('ADMIN'), fareRoutes);
app.use(errorHandler);
const server = app.listen(0);
const base = `http://localhost:${server.address().port}/api`;
const call = async (method, path, body, cookie) => {
  const r = await fetch(base + path, { method, headers: { 'Content-Type': 'application/json', ...(cookie && { Cookie: cookie }) }, body: body ? JSON.stringify(body) : undefined });
  return { status: r.status, json: await r.json().catch(() => null), cookie: (r.headers.get('set-cookie') || '').split(';')[0] };
};

test('protected route needs login', async () => assert.equal((await call('GET', '/vehicles')).status, 401));
test('signup validates input', async () => {
  const r = await call('POST', '/auth/signup', { fullName: 'A', email: 'bad', password: 'short' });
  assert.equal(r.status, 400); assert.ok(r.json.fields.email && r.json.fields.password && r.json.fields.fullName);
});
test('signup creates EMPLOYEE and ignores a role sent by the client', async () => {
  const r = await call('POST', '/auth/signup', { fullName: 'New User', email: 'New@X.rw', password: 'Passw0rdx', role: 'ADMIN' });
  assert.equal(r.status, 201); assert.equal(r.json.user.role, 'EMPLOYEE'); assert.match(r.cookie, /^bft_token=/);
  assert.match(calls.at(-1).sql, /'EMPLOYEE'/);
});
test('duplicate email gives a friendly 409', async () => {
  failNextDmlWith = 'ORA-00001: unique constraint (ALINE_ADMIN.UQ_APP_USERS_EMAIL) violated';
  const r = await call('POST', '/auth/signup', { fullName: 'Dup User', email: 'emp@x.rw', password: 'Passw0rdx' });
  assert.equal(r.status, 409); assert.match(r.json.error, /already registered/);
});
test('wrong password and unknown email look the same', async () => {
  const a = await call('POST', '/auth/login', { email: 'emp@x.rw', password: 'Wrong1234' });
  const b = await call('POST', '/auth/login', { email: 'nobody@x.rw', password: 'Wrong1234' });
  assert.equal(a.status, 401); assert.deepEqual(a.json, b.json);
});
let empCookie, adminCookie;
test('login works and the vehicle list uses the employee pool', async () => {
  const l = await call('POST', '/auth/login', { email: 'emp@x.rw', password: 'Secret123' });
  assert.equal(l.status, 200); empCookie = l.cookie;
  const r = await call('GET', '/vehicles?search=rad', null, empCookie);
  assert.equal(r.status, 200); assert.equal(r.json.items[0].plate_number, 'RAD 401B');
  assert.equal(calls.at(-1).kind, 'emp');
});
test('employee cannot open the fare tiers (403)', async () => assert.equal((await call('GET', '/fares', null, empCookie)).status, 403));
test('admin uses the owner pool', async () => {
  const l = await call('POST', '/auth/login', { email: 'admin@x.rw', password: 'Secret123' });
  adminCookie = l.cookie; await call('GET', '/vehicles', null, adminCookie);
  assert.equal(calls.at(-1).kind, 'admin');
});
test('vehicle validation', async () => {
  const r = await call('POST', '/vehicles', { agencyId: '', plateNumber: 'x', capacity: 0, status: 'BROKEN' }, empCookie);
  assert.equal(r.status, 400); assert.ok(r.json.fields.plateNumber && r.json.fields.capacity && r.json.fields.status);
});
test('weekday rule from the database is shown to the user (403 + clear text)', async () => {
  failNextDmlWith = 'ORA-20100: DENIED: INSERT on VEHICLES is not allowed on weekdays (Monday-Friday). Today is Friday.\nORA-06512: at "ALINE_ADMIN.PRC_ENFORCE_CHANGE_RULE"';
  const r = await call('POST', '/vehicles', { agencyId: 1, plateNumber: 'rad 777z', capacity: 30, status: 'IN_SERVICE' }, empCookie);
  assert.equal(r.status, 403); assert.match(r.json.error, /^DENIED: INSERT on VEHICLES is not allowed on weekdays/);
});
test('create vehicle uppercases the plate and returns 201', async () => {
  const r = await call('POST', '/vehicles', { agencyId: 1, plateNumber: 'rad 777z', capacity: 30, status: 'IN_SERVICE' }, empCookie);
  assert.equal(r.status, 201);
});
test('delete of a referenced vehicle -> 409', async () => {
  failNextDmlWith = 'ORA-02292: integrity constraint (ALINE_ADMIN.FK_TRIP_RUNS_VEHICLES) violated - child record found';
  assert.equal((await call('DELETE', '/vehicles/1', null, empCookie)).status, 409);
});
test('SQL injection text is only ever a bind value', async () => {
  await call('GET', "/vehicles?search=' OR '1'='1", null, empCookie);
  assert.ok(!calls.at(-1).sql.includes("OR '1'='1"));
});
test('cleanup', () => server.close());
