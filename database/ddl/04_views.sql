/* =============================================================================
   Name:         Uwimana Aline
   Student ID:   20251SEN260
   Group:        B
   Project:      busFareTrack (Public Bus Trip and Fare/Revenue Monitor)
   PDB / Schema: b_20251sen260_aline_bft_db / ALINE_ADMIN
   Script:       database/ddl/04_views.sql
   Purpose:      Task 6: four views - reporting join, GROUP BY summary, WITH READ ONLY and WITH CHECK OPTION - each queried at the end.
   ============================================================================= */

SET ECHO ON
SET LINESIZE 180
SET PAGESIZE 60

-- 1) REPORTING VIEW: joins agency, route, fare rule and fare tier into one readable list (used by managers and the dashboard)
CREATE OR REPLACE VIEW vw_route_fare_overview AS
SELECT a.agency_name,
       r.route_id,
       r.route_short_name,
       r.route_long_name,
       r.route_desc,
       fa.fare_id,
       fa.price     AS fare_rwf,
       fa.transfers
FROM   routes r
JOIN   agency a            ON a.agency_id = r.agency_id
LEFT JOIN fare_rules fr    ON fr.route_id = r.route_id
LEFT JOIN fare_attributes fa ON fa.fare_id = fr.fare_id;

-- 2) SUMMARY VIEW (GROUP BY): expected vs collected revenue per day and route. Fares are totalled per run first
--    so a run's expected revenue is not counted once per tap.
CREATE OR REPLACE VIEW vw_daily_route_revenue AS
SELECT tr.run_date,
       t.route_id,
       r.route_short_name,
       COUNT(tr.run_id)                         AS run_count,
       SUM(tr.expected_revenue_rwf)             AS expected_rwf,
       SUM(NVL(f.collected_rwf, 0))             AS actual_rwf,
       SUM(NVL(f.taps, 0))                      AS valid_taps,
       SUM(NVL(f.collected_rwf, 0)) - SUM(tr.expected_revenue_rwf) AS variance_rwf
FROM   trip_runs tr
JOIN   trips  t ON t.trip_id  = tr.trip_id
JOIN   routes r ON r.route_id = t.route_id
LEFT JOIN (SELECT run_id, SUM(amount_rwf) AS collected_rwf, COUNT(*) AS taps
           FROM   fare_transactions
           WHERE  txn_status = 'VALID'
           GROUP  BY run_id) f ON f.run_id = tr.run_id
WHERE  tr.run_status <> 'CANCELLED'
GROUP  BY tr.run_date, t.route_id, r.route_short_name;

-- 3) PROTECTED VIEW - WITH READ ONLY: managers and the dashboard may look at tariffs but never change them through this view.
CREATE OR REPLACE VIEW vw_tariff_catalog AS
SELECT fare_id, agency_id, price AS price_rwf, payment_method, transfers
FROM   fare_attributes
WITH READ ONLY;

-- 4) PROTECTED VIEW - WITH CHECK OPTION: data-entry staff may register buses only as IN_SERVICE through this view;
--    inserting or updating a row so that it falls outside the WHERE clause is rejected (ORA-01402).
CREATE OR REPLACE VIEW vw_active_vehicles AS
SELECT vehicle_id, agency_id, plate_number, capacity, status
FROM   vehicles
WHERE  status = 'IN_SERVICE'
WITH CHECK OPTION CONSTRAINT ck_vw_active_vehicles_status;

-- ===== query every view and keep the output as evidence =====
SELECT * FROM vw_route_fare_overview ORDER BY agency_name, route_short_name FETCH FIRST 10 ROWS ONLY;
SELECT * FROM vw_daily_route_revenue ORDER BY run_date, route_short_name FETCH FIRST 10 ROWS ONLY;
SELECT * FROM vw_tariff_catalog ORDER BY fare_id FETCH FIRST 10 ROWS ONLY;
SELECT * FROM vw_active_vehicles ORDER BY vehicle_id FETCH FIRST 10 ROWS ONLY;

-- proof that the two protected views really protect:
INSERT INTO vw_tariff_catalog (fare_id, agency_id, price_rwf, payment_method, transfers) VALUES (9999, 1, 100, 0, 0);   -- ORA-42399 (read only view)
INSERT INTO vw_active_vehicles (agency_id, plate_number, capacity, status) VALUES (1, 'RAD 999Z', 30, 'MAINTENANCE');   -- ORA-01402 (check option)
ROLLBACK;

SELECT view_name, read_only FROM user_views WHERE view_name LIKE 'VW\_%' ESCAPE '\' ORDER BY view_name;
