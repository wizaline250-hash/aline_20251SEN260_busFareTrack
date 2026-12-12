/* =============================================================================
   Name:         Uwimana Aline
   Student ID:   20251SEN260
   Group:        B
   Project:      busFareTrack (Public Bus Trip and Fare/Revenue Monitor)
   PDB / Schema: b_20251sen260_aline_bft_db / ALINE_ADMIN
   Script:       queries/02_group_by.sql
   Purpose:      Task 10: GROUP BY / HAVING queries.
   ============================================================================= */

SET LINESIZE 180
SET PAGESIZE 60

-- G1: routes, trips and fare range per operator
SELECT a.agency_name, COUNT(DISTINCT r.route_id) AS routes, COUNT(DISTINCT t.trip_id) AS trips,
       MIN(fa.price) AS min_fare, ROUND(AVG(fa.price), 1) AS avg_fare, MAX(fa.price) AS max_fare
FROM   agency a LEFT JOIN routes r ON r.agency_id = a.agency_id LEFT JOIN trips t ON t.route_id = r.route_id
LEFT JOIN fare_attributes fa ON fa.agency_id = a.agency_id
GROUP  BY a.agency_name ORDER BY a.agency_name;

-- G2: busiest stops (named stops used by 10 or more timetable events) - HAVING
SELECT s.stop_name, COUNT(*) AS timetable_events FROM stops s JOIN stop_times st ON st.stop_id = s.stop_id
WHERE s.is_named = 'Y' GROUP BY s.stop_name HAVING COUNT(*) >= 10 ORDER BY timetable_events DESC;

-- G3: daily network revenue (uses the summary view)
SELECT run_date, SUM(expected_rwf) AS expected, SUM(actual_rwf) AS actual, SUM(variance_rwf) AS variance FROM vw_daily_route_revenue GROUP BY run_date ORDER BY run_date;

-- G4: payment channels after cleaning (spelling variants merged)
SELECT payment_channel, COUNT(*) AS taps FROM fare_transactions GROUP BY payment_channel;
