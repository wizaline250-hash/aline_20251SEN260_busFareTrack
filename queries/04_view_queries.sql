/* =============================================================================
   Name:         Uwimana Aline
   Student ID:   20251SEN260
   Group:        B
   Project:      busFareTrack (Public Bus Trip and Fare/Revenue Monitor)
   PDB / Schema: b_20251sen260_aline_bft_db / ALINE_ADMIN
   Script:       queries/04_view_queries.sql
   Purpose:      Task 6/10: query each view.
   ============================================================================= */

SET LINESIZE 180
SET PAGESIZE 60

SELECT * FROM vw_route_fare_overview ORDER BY agency_name, route_short_name FETCH FIRST 10 ROWS ONLY;
SELECT * FROM vw_daily_route_revenue ORDER BY run_date, route_short_name FETCH FIRST 10 ROWS ONLY;
SELECT * FROM vw_tariff_catalog ORDER BY fare_id FETCH FIRST 10 ROWS ONLY;
SELECT * FROM vw_active_vehicles ORDER BY vehicle_id FETCH FIRST 10 ROWS ONLY;
