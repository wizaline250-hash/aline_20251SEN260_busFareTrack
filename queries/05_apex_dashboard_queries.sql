/* =============================================================================
   Name:         Uwimana Aline
   Student ID:   20251SEN260
   Group:        B
   Project:      busFareTrack (Public Bus Trip and Fare/Revenue Monitor)
   PDB / Schema: b_20251sen260_aline_bft_db / ALINE_ADMIN
   Script:       queries/05_apex_dashboard_queries.sql
   Purpose:      Oracle APEX region queries (route revenue, trips per bus, open alerts) on the new schema.
   ============================================================================= */

SET LINESIZE 180
SET PAGESIZE 60

-- Region 1: revenue by route and day
SELECT run_date, route_short_name, expected_rwf, actual_rwf, variance_rwf FROM vw_daily_route_revenue ORDER BY run_date DESC, route_short_name;
-- Region 2: trips per bus
SELECT v.plate_number, COUNT(tr.run_id) AS runs FROM vehicles v LEFT JOIN trip_runs tr ON tr.vehicle_id = v.vehicle_id GROUP BY v.plate_number ORDER BY runs DESC;
-- Region 3: open revenue alerts
SELECT a.alert_id, a.alert_date, r.route_short_name, v.plate_number, a.shortfall_rwf, a.severity
FROM revenue_alerts a JOIN routes r ON r.route_id = a.route_id JOIN vehicles v ON v.vehicle_id = a.vehicle_id
WHERE a.alert_status = 'OPEN' ORDER BY a.severity, a.alert_date DESC;
