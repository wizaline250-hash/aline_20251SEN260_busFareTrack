import { Router } from 'express';
import { z } from 'zod';
import { query, execute, transaction } from '../db.js';
import { ah, HttpError } from '../errors.js';

// ADMIN only (mounted with requireRole('ADMIN')) -> always the owner connection
const router = Router();
const idParam = z.coerce.number().int().min(0);

const bodySchema = z.object({
  agencyId: z.coerce.number().int().positive('Choose an operator'),
  price: z.coerce.number().positive('Must be above 0').max(1e6).refine((n) => Number.isInteger(n * 100), 'At most 2 decimals'),
  paymentMethod: z.coerce.number().int().min(0).max(1),
  transfers: z.coerce.number().int().min(0).max(2),
});

const SELECT = `SELECT f.fare_id, f.agency_id, a.agency_name, f.price, f.currency_type, f.payment_method, f.transfers,
                       (SELECT COUNT(*) FROM fare_rules fr WHERE fr.fare_id = f.fare_id) AS routes_using
                  FROM fare_attributes f JOIN agency a ON a.agency_id = f.agency_id`;

router.get('/', ah(async (req, res) => {
  res.json({ items: await query('admin', `${SELECT} ORDER BY f.fare_id`) });
}));

router.post('/', ah(async (req, res) => {
  const b = bodySchema.parse(req.body);
  const id = await transaction('admin', async ({ step, rows }) => {
    const [{ next_id }] = await rows(`SELECT NVL(MAX(fare_id), -1) + 1 AS next_id FROM fare_attributes`);
    await step(`INSERT INTO fare_attributes (fare_id, price, payment_method, transfers, agency_id) VALUES (:id, :p, :pm, :t, :a)`,
      { id: next_id, p: b.price, pm: b.paymentMethod, t: b.transfers, a: b.agencyId });
    return next_id;
  });
  const [row] = await query('admin', `${SELECT} WHERE f.fare_id = :id`, { id });
  res.status(201).json(row);
}));

router.put('/:id', ah(async (req, res) => {
  const id = idParam.parse(req.params.id);
  const b = bodySchema.parse(req.body);
  await transaction('admin', async ({ step, rows }) => {
    const [cur] = await rows(`SELECT fare_id FROM fare_attributes WHERE fare_id = :id FOR UPDATE`, { id });
    if (!cur) throw new HttpError(404, 'Fare not found.');
    await step(`BEGIN prc_update_tariff(:id, :p); END;`, { id, p: b.price });          // validates against MAX_FARE_RWF and audits
    await step(`UPDATE fare_attributes SET payment_method = :pm, transfers = :t, agency_id = :a WHERE fare_id = :id`,
      { pm: b.paymentMethod, t: b.transfers, a: b.agencyId, id });
  });
  const [row] = await query('admin', `${SELECT} WHERE f.fare_id = :id`, { id });
  res.json(row);
}));

router.delete('/:id', ah(async (req, res) => {
  const id = idParam.parse(req.params.id);
  const r = await execute('admin', `DELETE FROM fare_attributes WHERE fare_id = :id`, { id });
  if (!r.rowsAffected) throw new HttpError(404, 'Fare not found.');
  res.status(204).end();
}));

export default router;
