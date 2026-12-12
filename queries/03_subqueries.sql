/* =============================================================================
   Name:         Uwimana Aline
   Student ID:   20251SEN260
   Group:        B
   Project:      busFareTrack (Public Bus Trip and Fare/Revenue Monitor)
   PDB / Schema: b_20251sen260_aline_bft_db / ALINE_ADMIN
   Script:       queries/03_subqueries.sql
   Purpose:      Task 10: subqueries (scalar, IN, correlated, inline view).
   ============================================================================= */

SET LINESIZE 180
SET PAGESIZE 60

-- S1: routes more expensive than the average fare (scalar subquery)
SELECT r.route_short_name, fa.price FROM routes r JOIN fare_rules fr ON fr.route_id = r.route_id JOIN fare_attributes fa ON fa.fare_id = fr.fare_id
WHERE fa.price > (SELECT AVG(price) FROM fare_attributes) ORDER BY fa.price DESC;

-- S2: buses that never recorded a fare (NOT IN / NOT EXISTS)
SELECT v.vehicle_id, v.plate_number, v.status FROM vehicles v
WHERE NOT EXISTS (SELECT 1 FROM trip_runs tr JOIN fare_transactions ft ON ft.run_id = tr.run_id WHERE tr.vehicle_id = v.vehicle_id);

-- S3: runs that collected less than 70 % of expected (correlated subquery)
SELECT tr.run_id, tr.run_date, tr.expected_revenue_rwf,
       (SELECT NVL(SUM(ft.amount_rwf), 0) FROM fare_transactions ft WHERE ft.run_id = tr.run_id) AS collected_rwf
FROM   trip_runs tr
WHERE  (SELECT NVL(SUM(ft.amount_rwf), 0) FROM fare_transactions ft WHERE ft.run_id = tr.run_id) < 0.7 * tr.expected_revenue_rwf
ORDER  BY tr.run_date, tr.run_id FETCH FIRST 15 ROWS ONLY;

-- S4: top 3 routes by revenue (inline view)
SELECT * FROM (SELECT route_short_name, SUM(actual_rwf) AS total FROM vw_daily_route_revenue GROUP BY route_short_name ORDER BY total DESC) WHERE ROWNUM <= 3;
