/* =============================================================================
   Name:         Uwimana Aline
   Student ID:   20251SEN260
   Group:        B
   Project:      busFareTrack (Public Bus Trip and Fare/Revenue Monitor)
   PDB / Schema: b_20251sen260_aline_bft_db / ALINE_ADMIN
   Script:       database/tests/10_validation.sql
   Purpose:      Task 10: compare counts, prove no child row lacks its parent, and re-check that all constraints are ENABLED and VALIDATED.
   ============================================================================= */

SET ECHO ON
SET LINESIZE 160
SELECT SYS_CONTEXT('USERENV','CON_NAME') AS pdb, SYS_CONTEXT('USERENV','SESSION_USER') AS db_user, SYSTIMESTAMP AS run_at FROM dual;

PROMPT === A. Row counts: staging (after cleaning) vs final tables
WITH raw AS (
  SELECT 'agency' AS tbl, (SELECT COUNT(*) FROM stg_agency) AS staging_rows, (SELECT COUNT(*) FROM agency) AS table_rows FROM dual
  UNION ALL
  SELECT 'calendar' AS tbl, (SELECT COUNT(*) FROM stg_calendar) AS staging_rows, (SELECT COUNT(*) FROM calendar) AS table_rows FROM dual
  UNION ALL
  SELECT 'routes' AS tbl, (SELECT COUNT(*) FROM stg_routes) AS staging_rows, (SELECT COUNT(*) FROM routes) AS table_rows FROM dual
  UNION ALL
  SELECT 'stops' AS tbl, (SELECT COUNT(*) FROM stg_stops) AS staging_rows, (SELECT COUNT(*) FROM stops) AS table_rows FROM dual
  UNION ALL
  SELECT 'fare_attributes' AS tbl, (SELECT COUNT(*) FROM stg_fare_attributes) AS staging_rows, (SELECT COUNT(*) FROM fare_attributes) AS table_rows FROM dual
  UNION ALL
  SELECT 'fare_rules' AS tbl, (SELECT COUNT(*) FROM stg_fare_rules) AS staging_rows, (SELECT COUNT(*) FROM fare_rules) AS table_rows FROM dual
  UNION ALL
  SELECT 'trips' AS tbl, (SELECT COUNT(*) FROM stg_trips) AS staging_rows, (SELECT COUNT(*) FROM trips) AS table_rows FROM dual
  UNION ALL
  SELECT 'stop_times' AS tbl, (SELECT COUNT(*) FROM stg_stop_times) AS staging_rows, (SELECT COUNT(*) FROM stop_times) AS table_rows FROM dual
  UNION ALL
  SELECT 'frequencies' AS tbl, (SELECT COUNT(*) FROM stg_frequencies) AS staging_rows, (SELECT COUNT(*) FROM frequencies) AS table_rows FROM dual
  UNION ALL
  SELECT 'vehicles' AS tbl, (SELECT COUNT(*) FROM stg_vehicles) AS staging_rows, (SELECT COUNT(*) FROM vehicles) AS table_rows FROM dual
  UNION ALL
  SELECT 'trip_runs' AS tbl, (SELECT COUNT(*) FROM stg_trip_runs) AS staging_rows, (SELECT COUNT(*) FROM trip_runs) AS table_rows FROM dual
  UNION ALL
  SELECT 'fare_transactions' AS tbl, (SELECT COUNT(*) FROM stg_fare_transactions) AS staging_rows, (SELECT COUNT(*) FROM fare_transactions) AS table_rows FROM dual
)
SELECT tbl, staging_rows, table_rows, staging_rows - table_rows AS difference FROM raw ORDER BY tbl;

-- Explain every difference with the raw files:
--   fare_rules: raw file has 62 rows; 9 point to routes that are not in routes.txt (110,120,121,122,210,307,323,405,407) -> in stg_rejects, 53 loaded.
--   fare_transactions: 5,480 raw rows - 20 duplicate taps = 5,460 loaded (see cleaning_log).
--   staging counts here are AFTER cleaning, so staging_rows - table_rows must be 0 on every line.
PROMPT === A2. Raw vs loaded, including what cleaning removed
SELECT table_name, step_desc, rows_changed FROM cleaning_log WHERE rows_changed > 0 ORDER BY step_no;
SELECT source_table, COUNT(*) AS quarantined_rows FROM stg_rejects GROUP BY source_table;

PROMPT === B. Orphans: every line must show 0
SELECT 'fk_routes_agency' AS fk_name, COUNT(*) AS orphan_rows FROM routes c WHERE c.agency_id IS NOT NULL AND NOT EXISTS (SELECT 1 FROM agency p WHERE p.agency_id = c.agency_id)
UNION ALL
SELECT 'fk_fare_attributes_agency' AS fk_name, COUNT(*) AS orphan_rows FROM fare_attributes c WHERE c.agency_id IS NOT NULL AND NOT EXISTS (SELECT 1 FROM agency p WHERE p.agency_id = c.agency_id)
UNION ALL
SELECT 'fk_fare_rules_fare_attributes' AS fk_name, COUNT(*) AS orphan_rows FROM fare_rules c WHERE c.fare_id IS NOT NULL AND NOT EXISTS (SELECT 1 FROM fare_attributes p WHERE p.fare_id = c.fare_id)
UNION ALL
SELECT 'fk_fare_rules_routes' AS fk_name, COUNT(*) AS orphan_rows FROM fare_rules c WHERE c.route_id IS NOT NULL AND NOT EXISTS (SELECT 1 FROM routes p WHERE p.route_id = c.route_id)
UNION ALL
SELECT 'fk_trips_routes' AS fk_name, COUNT(*) AS orphan_rows FROM trips c WHERE c.route_id IS NOT NULL AND NOT EXISTS (SELECT 1 FROM routes p WHERE p.route_id = c.route_id)
UNION ALL
SELECT 'fk_trips_calendar' AS fk_name, COUNT(*) AS orphan_rows FROM trips c WHERE c.service_id IS NOT NULL AND NOT EXISTS (SELECT 1 FROM calendar p WHERE p.service_id = c.service_id)
UNION ALL
SELECT 'fk_stop_times_trips' AS fk_name, COUNT(*) AS orphan_rows FROM stop_times c WHERE c.trip_id IS NOT NULL AND NOT EXISTS (SELECT 1 FROM trips p WHERE p.trip_id = c.trip_id)
UNION ALL
SELECT 'fk_stop_times_stops' AS fk_name, COUNT(*) AS orphan_rows FROM stop_times c WHERE c.stop_id IS NOT NULL AND NOT EXISTS (SELECT 1 FROM stops p WHERE p.stop_id = c.stop_id)
UNION ALL
SELECT 'fk_frequencies_trips' AS fk_name, COUNT(*) AS orphan_rows FROM frequencies c WHERE c.trip_id IS NOT NULL AND NOT EXISTS (SELECT 1 FROM trips p WHERE p.trip_id = c.trip_id)
UNION ALL
SELECT 'fk_vehicles_agency' AS fk_name, COUNT(*) AS orphan_rows FROM vehicles c WHERE c.agency_id IS NOT NULL AND NOT EXISTS (SELECT 1 FROM agency p WHERE p.agency_id = c.agency_id)
UNION ALL
SELECT 'fk_trip_runs_trips' AS fk_name, COUNT(*) AS orphan_rows FROM trip_runs c WHERE c.trip_id IS NOT NULL AND NOT EXISTS (SELECT 1 FROM trips p WHERE p.trip_id = c.trip_id)
UNION ALL
SELECT 'fk_trip_runs_vehicles' AS fk_name, COUNT(*) AS orphan_rows FROM trip_runs c WHERE c.vehicle_id IS NOT NULL AND NOT EXISTS (SELECT 1 FROM vehicles p WHERE p.vehicle_id = c.vehicle_id)
UNION ALL
SELECT 'fk_fare_transactions_trip_runs' AS fk_name, COUNT(*) AS orphan_rows FROM fare_transactions c WHERE c.run_id IS NOT NULL AND NOT EXISTS (SELECT 1 FROM trip_runs p WHERE p.run_id = c.run_id)
UNION ALL
SELECT 'fk_fare_transactions_fare_attributes' AS fk_name, COUNT(*) AS orphan_rows FROM fare_transactions c WHERE c.fare_id IS NOT NULL AND NOT EXISTS (SELECT 1 FROM fare_attributes p WHERE p.fare_id = c.fare_id)
UNION ALL
SELECT 'fk_daily_revenue_routes' AS fk_name, COUNT(*) AS orphan_rows FROM daily_revenue c WHERE c.route_id IS NOT NULL AND NOT EXISTS (SELECT 1 FROM routes p WHERE p.route_id = c.route_id)
UNION ALL
SELECT 'fk_daily_revenue_vehicles' AS fk_name, COUNT(*) AS orphan_rows FROM daily_revenue c WHERE c.vehicle_id IS NOT NULL AND NOT EXISTS (SELECT 1 FROM vehicles p WHERE p.vehicle_id = c.vehicle_id)
UNION ALL
SELECT 'fk_revenue_alerts_routes' AS fk_name, COUNT(*) AS orphan_rows FROM revenue_alerts c WHERE c.route_id IS NOT NULL AND NOT EXISTS (SELECT 1 FROM routes p WHERE p.route_id = c.route_id)
UNION ALL
SELECT 'fk_revenue_alerts_vehicles' AS fk_name, COUNT(*) AS orphan_rows FROM revenue_alerts c WHERE c.vehicle_id IS NOT NULL AND NOT EXISTS (SELECT 1 FROM vehicles p WHERE p.vehicle_id = c.vehicle_id)
UNION ALL
SELECT 'fk_revenue_alerts_trip_runs' AS fk_name, COUNT(*) AS orphan_rows FROM revenue_alerts c WHERE c.run_id IS NOT NULL AND NOT EXISTS (SELECT 1 FROM trip_runs p WHERE p.run_id = c.run_id);

PROMPT === C. Constraints still ENABLED and VALIDATED (must return 0 rows)
SELECT table_name, constraint_name, status, validated FROM user_constraints
WHERE  table_name IN ('AGENCY','CALENDAR','ROUTES','STOPS','FARE_ATTRIBUTES','FARE_RULES','TRIPS','STOP_TIMES','FREQUENCIES','VEHICLES','TRIP_RUNS','FARE_TRANSACTIONS','DAILY_REVENUE','REVENUE_ALERTS','AUDIT_LOG','HOLIDAYS','SETTINGS') AND (status <> 'ENABLED' OR validated <> 'VALIDATED');

PROMPT === D. Main tables hold 100-500+ rows
SELECT 'stops' AS tbl, COUNT(*) AS n FROM stops UNION ALL SELECT 'stop_times', COUNT(*) FROM stop_times UNION ALL
SELECT 'trips', COUNT(*) FROM trips UNION ALL SELECT 'trip_runs', COUNT(*) FROM trip_runs UNION ALL SELECT 'fare_transactions', COUNT(*) FROM fare_transactions;
