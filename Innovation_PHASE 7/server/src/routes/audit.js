import { Router } from 'express';
import { query } from '../db.js';
import { ah } from '../errors.js';

const router = Router();   // ADMIN only

router.get('/', ah(async (req, res) => {
  const lim = Math.min(500, Math.max(1, Number(req.query.limit) || 100));
  const binds = { lim }; let w = '';
  if (req.query.result === 'ALLOWED' || req.query.result === 'DENIED') { w = ` WHERE result = :r`; binds.r = req.query.result; }
  const items = await query('admin',
    `SELECT audit_id, event_time, db_user, object_name, action_type, target_key, result, detail_message
       FROM audit_log${w} ORDER BY audit_id DESC FETCH FIRST :lim ROWS ONLY`, binds);
  res.json({ items });
}));

export default router;
