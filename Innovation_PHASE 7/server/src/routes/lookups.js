import { Router } from 'express';
import { query, kindFor } from '../db.js';
import { ah } from '../errors.js';

const router = Router();

// dropdown data for the forms
router.get('/', ah(async (req, res) => {
  const kind = kindFor(req.user);
  const [agencies, routes, vehicles] = await Promise.all([
    query(kind, `SELECT agency_id, agency_name FROM agency ORDER BY agency_name`),
    query(kind, `SELECT route_id, route_short_name, route_long_name FROM routes ORDER BY route_short_name`),
    query(kind, `SELECT vehicle_id, plate_number FROM vehicles ORDER BY plate_number`),
  ]);
  res.json({ agencies, routes, vehicles });
}));

export default router;
