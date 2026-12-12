import { Router } from 'express';
import { z } from 'zod';
import { oracledb, query, execute, kindFor } from '../db.js';
import { ah, HttpError } from '../errors.js';

const router = Router();
const STATUS = ['IN_SERVICE', 'MAINTENANCE', 'OUT_OF_SERVICE'];

const bodySchema = z.object({
  agencyId: z.coerce.number().int().positive('Choose an operator'),
  plateNumber: z.string().trim().toUpperCase().min(3, 'Too short').max(12, 'At most 12 characters'),
  capacity: z.coerce.number().int().min(1, 'At least 1').max(200, 'At most 200'),
  status: z.enum(STATUS),
});
const idParam = z.coerce.number().int().positive();

const SELECT = `SELECT v.vehicle_id, v.agency_id, a.agency_name, v.plate_number, v.capacity, v.status, v.created_at
                  FROM vehicles v JOIN agency a ON a.agency_id = v.agency_id`;

router.get('/', ah(async (req, res) => {
  const page = Math.max(1, Number(req.query.page) || 1);
  const size = Math.min(100, Math.max(1, Number(req.query.pageSize) || 10));
  const where = []; const binds = {};
  if (req.query.search) { where.push(`UPPER(v.plate_number) LIKE :s`); binds.s = `%${String(req.query.search).toUpperCase()}%`; }
  if (req.query.status && STATUS.includes(req.query.status)) { where.push(`v.status = :st`); binds.st = req.query.status; }
  const w = where.length ? ` WHERE ${where.join(' AND ')}` : '';
  const kind = kindFor(req.user);
  const [{ total }] = await query(kind, `SELECT COUNT(*) AS total FROM vehicles v${w}`, binds);
  const items = await query(kind, `${SELECT}${w} ORDER BY v.vehicle_id OFFSET :off ROWS FETCH NEXT :lim ROWS ONLY`,
    { ...binds, off: (page - 1) * size, lim: size });
  res.json({ items, total, page, pageSize: size });
}));

router.get('/:id', ah(async (req, res) => {
  const id = idParam.parse(req.params.id);
  const rows = await query(kindFor(req.user), `${SELECT} WHERE v.vehicle_id = :id`, { id });
  if (!rows[0]) throw new HttpError(404, 'Vehicle not found.');
  res.json(rows[0]);
}));

router.post('/', ah(async (req, res) => {
  const b = bodySchema.parse(req.body);
  const kind = kindFor(req.user);
  const r = await execute(kind,
    `INSERT INTO vehicles (agency_id, plate_number, capacity, status) VALUES (:a, :p, :c, :s) RETURNING vehicle_id INTO :id`,
    { a: b.agencyId, p: b.plateNumber, c: b.capacity, s: b.status, id: { dir: oracledb.BIND_OUT, type: oracledb.NUMBER } });
  const [row] = await query(kind, `${SELECT} WHERE v.vehicle_id = :id`, { id: r.outBinds.id[0] });
  res.status(201).json(row);
}));

router.put('/:id', ah(async (req, res) => {
  const id = idParam.parse(req.params.id);
  const b = bodySchema.parse(req.body);
  const kind = kindFor(req.user);
  const r = await execute(kind,
    `UPDATE vehicles SET agency_id = :a, plate_number = :p, capacity = :c, status = :s WHERE vehicle_id = :id`,
    { a: b.agencyId, p: b.plateNumber, c: b.capacity, s: b.status, id });
  if (!r.rowsAffected) throw new HttpError(404, 'Vehicle not found.');
  const [row] = await query(kind, `${SELECT} WHERE v.vehicle_id = :id`, { id });
  res.json(row);
}));

router.delete('/:id', ah(async (req, res) => {
  const id = idParam.parse(req.params.id);
  const r = await execute(kindFor(req.user), `DELETE FROM vehicles WHERE vehicle_id = :id`, { id });
  if (!r.rowsAffected) throw new HttpError(404, 'Vehicle not found.');
  res.status(204).end();
}));

export default router;
