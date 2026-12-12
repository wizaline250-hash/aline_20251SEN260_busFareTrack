/* =============================================================================
   Name:         Uwimana Aline
   Student ID:   20251SEN260
   Group:        B
   Project:      busFareTrack (Public Bus Trip and Fare/Revenue Monitor)
   PDB / Schema: b_20251sen260_aline_bft_db / ALINE_ADMIN
   Script:       queries/01_joins.sql
   Purpose:      Task 10: join queries (inner, outer, multi-table).
   ============================================================================= */

SET LINESIZE 180
SET PAGESIZE 60

-- J1: routes with operator and fare (inner + outer join)
SELECT a.agency_name, r.route_short_name, r.route_long_name, fa.price AS fare_rwf
FROM   routes r JOIN agency a ON a.agency_id = r.agency_id
LEFT JOIN fare_rules fr ON fr.route_id = r.route_id LEFT JOIN fare_attributes fa ON fa.fare_id = fr.fare_id
ORDER  BY a.agency_name, r.route_short_name FETCH FIRST 15 ROWS ONLY;

-- J2: ordered stops of the first trip of route 101 (4-table join)
SELECT r.route_short_name, t.trip_id, st.stop_sequence, s.stop_name, st.arrival_time
FROM   trips t JOIN routes r ON r.route_id = t.route_id JOIN stop_times st ON st.trip_id = t.trip_id JOIN stops s ON s.stop_id = st.stop_id
WHERE  t.trip_id = (SELECT MIN(trip_id) FROM trips WHERE route_id = 101)
ORDER  BY st.stop_sequence;

-- J3: routes that have NO fare rule (anti-join) - 2 routes were found in the raw data
SELECT r.route_id, r.route_short_name FROM routes r WHERE NOT EXISTS (SELECT 1 FROM fare_rules fr WHERE fr.route_id = r.route_id);

-- J4: money chain run -> trip -> route -> bus for one day
SELECT tr.run_date, r.route_short_name, v.plate_number, COUNT(ft.txn_id) AS taps, SUM(ft.amount_rwf) AS collected_rwf
FROM   trip_runs tr JOIN trips t ON t.trip_id = tr.trip_id JOIN routes r ON r.route_id = t.route_id
JOIN   vehicles v ON v.vehicle_id = tr.vehicle_id LEFT JOIN fare_transactions ft ON ft.run_id = tr.run_id
WHERE  tr.run_date = DATE '2026-11-16'
GROUP  BY tr.run_date, r.route_short_name, v.plate_number ORDER BY collected_rwf DESC NULLS LAST;
