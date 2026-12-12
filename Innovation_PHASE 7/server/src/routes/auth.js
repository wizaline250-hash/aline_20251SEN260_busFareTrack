import { Router } from 'express';
import bcrypt from 'bcryptjs';
import { z } from 'zod';
import { oracledb, query, execute } from '../db.js';
import { ah, HttpError } from '../errors.js';
import { issueToken, setAuthCookie, clearAuthCookie, requireAuth } from '../auth.js';

const router = Router();
const DUMMY_HASH = bcrypt.hashSync('not-a-real-password', 12);   // equalises timing when the email is unknown

const signupSchema = z.object({
  fullName: z.string().trim().min(2, 'Enter your full name').max(80),
  email: z.string().trim().toLowerCase().email('Enter a valid email').max(120),
  password: z.string().min(8, 'At least 8 characters').max(72, 'At most 72 characters')
    .regex(/[A-Za-z]/, 'Include a letter').regex(/\d/, 'Include a number'),
});
const loginSchema = z.object({
  email: z.string().trim().toLowerCase().email('Enter a valid email'),
  password: z.string().min(1, 'Enter your password').max(72),
});

const publicUser = (u) => ({ userId: u.userId, fullName: u.fullName, email: u.email, role: u.role });

router.post('/signup', ah(async (req, res) => {
  const { fullName, email, password } = signupSchema.parse(req.body);
  const hash = await bcrypt.hash(password, 12);
  // the role is NEVER taken from the request: every signup is an EMPLOYEE
  const r = await execute('admin',
    `INSERT INTO app_users (full_name, email, password_hash, role) VALUES (:n, :e, :h, 'EMPLOYEE') RETURNING user_id INTO :id`,
    { n: fullName, e: email, h: hash, id: { dir: oracledb.BIND_OUT, type: oracledb.NUMBER } });
  const user = { userId: r.outBinds.id[0], fullName, email, role: 'EMPLOYEE' };
  setAuthCookie(res, issueToken(user));
  res.status(201).json({ user: publicUser(user) });
}));

router.post('/login', ah(async (req, res) => {
  const { email, password } = loginSchema.parse(req.body);
  const rows = await query('admin',
    `SELECT user_id, full_name, email, password_hash, role, is_active FROM app_users WHERE email = :e`, { e: email });
  const row = rows[0];
  const ok = await bcrypt.compare(password, row ? row.password_hash : DUMMY_HASH);
  if (!row || !ok || row.is_active !== 'Y') throw new HttpError(401, 'Wrong email or password.');
  const user = { userId: row.user_id, fullName: row.full_name, email: row.email, role: row.role };
  setAuthCookie(res, issueToken(user));
  res.json({ user: publicUser(user) });
}));

router.post('/logout', (req, res) => {
  clearAuthCookie(res);
  res.json({ ok: true });
});

router.get('/me', requireAuth, (req, res) => res.json({ user: publicUser(req.user) }));

export default router;
