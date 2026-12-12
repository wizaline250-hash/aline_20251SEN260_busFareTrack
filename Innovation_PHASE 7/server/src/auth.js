import jwt from 'jsonwebtoken';
import { config } from './config.js';
import { HttpError } from './errors.js';

export const COOKIE = 'bft_token';
const TWO_HOURS = 2 * 60 * 60;

export function issueToken(user) {
  return jwt.sign({ sub: user.userId, role: user.role, name: user.fullName, email: user.email }, config.jwtSecret, {
    algorithm: 'HS256',
    expiresIn: TWO_HOURS,
  });
}

export function setAuthCookie(res, token) {
  res.cookie(COOKIE, token, {
    httpOnly: true,                                  // JavaScript in the browser cannot read it
    sameSite: 'lax',
    secure: config.nodeEnv === 'production',
    maxAge: TWO_HOURS * 1000,
  });
}

export const clearAuthCookie = (res) => res.clearCookie(COOKIE);

export function requireAuth(req, res, next) {
  const token = req.cookies?.[COOKIE];
  if (!token) return next(new HttpError(401, 'Please sign in.'));
  try {
    const p = jwt.verify(token, config.jwtSecret, { algorithms: ['HS256'] });
    req.user = { userId: p.sub, role: p.role, fullName: p.name, email: p.email };
    return next();
  } catch {
    return next(new HttpError(401, 'Your session has expired. Please sign in again.'));
  }
}

export const requireRole = (...roles) => (req, res, next) =>
  roles.includes(req.user?.role) ? next() : next(new HttpError(403, 'You do not have access to this page.'));
