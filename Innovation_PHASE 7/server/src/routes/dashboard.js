import { Router } from 'express';
import { query, kindFor } from '../db.js';
import { ah } from '../errors.js';

const router = Router();

router.get('/', ah(async (req, res) => {
  const kind = kindFor(req.user);
  const [totals, openAlerts, fleet, days, topRoutes] = await Promise.all([
    query(kind, `SELECT NVL(SUM(expected_rwf), 0) AS expected, NVL(SUM(actual_rwf), 0) AS actual, COUNT(DISTINCT run_date) AS days FROM vw_daily_route_revenue`),
    query(kind, `SELECT COUNT(*) AS n FROM revenue_alerts WHERE alert_status = 'OPEN'`),
    query(kind, `SELECT status, COUNT(*) AS n FROM vehicles GROUP BY status ORDER BY status`),
    query(kind, `SELECT * FROM (SELECT run_date, SUM(expected_rwf) AS expected, SUM(actual_rwf) AS actual
                                  FROM vw_daily_route_revenue GROUP BY run_date ORDER BY run_date DESC) WHERE ROWNUM <= 14`),
    query(kind, `SELECT * FROM (SELECT route_short_name, SUM(actual_rwf) AS total FROM vw_daily_route_revenue
                                  GROUP BY route_short_name ORDER BY total DESC) WHERE ROWNUM <= 5`),
  ]);
  res.json({ totals: totals[0], openAlerts: openAlerts[0].n, fleet, days: days.reverse(), topRoutes });
}));

export default router;
