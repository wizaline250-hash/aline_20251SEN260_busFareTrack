import { Router } from 'express';
import { z } from 'zod';
import { oracledb, query, execute, transaction, kindFor } from '../db.js';
import { ah, HttpError } from '../errors.js';

const router = Router();
const SEVERITY = ['LOW', 'MEDIUM', 'HIGH'];
const STATUS = ['OPEN', 'INVESTIGATING', 'RESOLVED'];
const idParam = z.coerce.number().int().positive();

const createSchema = z.object({
  alertDate: z.string().regex(/^\d{4}-\d{2}-\d{2}$/, 'Use a date'),
  routeId: z.coerce.number().int().positive('Choose a route'),
  vehicleId: z.coerce.number().int().positive('Choose a bus'),
  expected: z.coerce.number().positive('Must be above 0').max(1e10),
  actual: z.coerce.number().min(0, 'Cannot be negative').max(1e10),
  severity: z.enum(SEVERITY),
  notes: z.string().trim().max(255).optional().default(''),
}).refine((v) => v.actual < v.expected, { path: ['actual'], message: 'Collected amount must be lower than expected' });

const updateSchema = z.object({
  status: z.enum(STATUS),
  severity: z.enum(SEVERITY),
  notes: z.string().trim().max(255).optional().default(''),
});

const SELECT = `SELECT a.alert_id, a.alert_date, a.route_id, r.route_short_name, a.vehicle_id, v.plate_number,
                       a.expected_revenue_rwf, a.actual_revenue_rwf, a.shortfall_rwf, a.severity, a.alert_status, a.notes, a.created_at
                  FROM revenue_alerts a JOIN routes r ON r.route_id = a.route_id JOIN vehicles v ON v.vehicle_id = a.vehicle_id`;

router.get('/', ah(async (req, res) => {
  const binds = {}; let w = '';
  if (req.query.status && STATUS.includes(req.query.status)) { w = ` WHERE a.alert_status = :st`; binds.st = req.query.status; }
  const items = await query(kindFor(req.user), `${SELECT}${w} ORDER BY a.alert_date DESC, a.alert_id DESC FETCH FIRST 200 ROWS ONLY`, binds);
  res.json({ items });
}));

router.post('/', ah(async (req, res) => {
  const b = createSchema.parse(req.body);
  const kind = kindFor(req.user);
  const r = await execute(kind,
    `INSERT INTO revenue_alerts (alert_date, route_id, vehicle_id, expected_revenue_rwf, actual_revenue_rwf, shortfall_rwf, severity, notes)
     VALUES (TO_DATE(:d, 'YYYY-MM-DD'), :rt, :v, :e, :a, :sf, :sev, :n) RETURNING alert_id INTO :id`,
    { d: b.alertDate, rt: b.routeId, v: b.vehicleId, e: b.expected, a: b.actual, sf: b.expected - b.actual, sev: b.severity,
      n: b.notes || null, id: { dir: oracledb.BIND_OUT, type: oracledb.NUMBER } });
  const [row] = await query(kind, `${SELECT} WHERE a.alert_id = :id`, { id: r.outBinds.id[0] });
  res.status(201).json(row);
}));

router.put('/:id', ah(async (req, res) => {
  const id = idParam.parse(req.params.id);
  const b = updateSchema.parse(req.body);
  const kind = kindFor(req.user);
  await transaction(kind, async ({ step, rows }) => {
    const [cur] = await rows(`SELECT alert_status FROM revenue_alerts WHERE alert_id = :id FOR UPDATE`, { id });
    if (!cur) throw new HttpError(404, 'Alert not found.');
    await step(`UPDATE revenue_alerts SET severity = :sev WHERE alert_id = :id`, { sev: b.severity, id });
    if (b.status === 'RESOLVED' && cur.alert_status !== 'RESOLVED') {
      await step(`BEGIN prc_resolve_alert(:id, :n); END;`, { id, n: b.notes || 'Resolved in web app' });   // audited PL/SQL procedure
    } else {
      await step(`UPDATE revenue_alerts SET alert_status = :st, notes = :n WHERE alert_id = :id`, { st: b.status, n: b.notes || null, id });
    }
  });
  const [row] = await query(kind, `${SELECT} WHERE a.alert_id = :id`, { id });
  res.json(row);
}));

router.delete('/:id', ah(async (req, res) => {
  const id = idParam.parse(req.params.id);
  const r = await execute(kindFor(req.user), `DELETE FROM revenue_alerts WHERE alert_id = :id`, { id });
  if (!r.rowsAffected) throw new HttpError(404, 'Alert not found.');
  res.status(204).end();
}));

export default router;
