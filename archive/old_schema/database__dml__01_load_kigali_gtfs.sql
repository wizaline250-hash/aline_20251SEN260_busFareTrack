-- =============================================================================
-- Project: busFareTrack (Kigali Transit & Bus Fare Monitoring System)
-- PDB:     b_20251sen260_aline_bft_db
-- Schema:  ALINE_ADMIN
-- File:    database/dml/01_load_kigali_gtfs.sql
-- Purpose: Load cleaned Kigali GTFS records in strict parent-to-child order
--          (Includes realistic Kigali corridor sample records + staging pattern)
-- =============================================================================

SET SERVEROUTPUT ON;

-- 1. PARENT: AGENCY (Kigali licensed bus operators)
MERGE INTO agency t
USING (
    SELECT 'KBS'  AS agency_id, 'Kigali Bus Services Ltd'     AS agency_name, 'https://www.kigalibusservices.rw' AS agency_url, 'Africa/Kigali' AS agency_timezone, 'rw' AS agency_lang, '+250788300101' AS agency_phone FROM dual UNION ALL
    SELECT 'RFTC' AS agency_id, 'Rwanda Federation of Transport Cooperatives' AS agency_name, 'https://www.rftc.rw' AS agency_url, 'Africa/Kigali' AS agency_timezone, 'rw' AS agency_lang, '+250788300202' AS agency_phone FROM dual UNION ALL
    SELECT 'RYL'  AS agency_id, 'Royal Express Kigali'        AS agency_name, 'https://www.royalexpress.rw'    AS agency_url, 'Africa/Kigali' AS agency_timezone, 'rw' AS agency_lang, '+250788300303' AS agency_phone FROM dual
) s
ON (t.agency_id = s.agency_id)
WHEN NOT MATCHED THEN
    INSERT (agency_id, agency_name, agency_url, agency_timezone, agency_lang, agency_phone)
    VALUES (s.agency_id, TRIM(s.agency_name), TRIM(s.agency_url), s.agency_timezone, s.agency_lang, s.agency_phone);

-- 2. PARENT: STOPS (Kigali terminals & corridor stops within Kigali bounds)
MERGE INTO stops t
USING (
    SELECT 'ST_NYB' AS stop_id, 'KGL-001' AS stop_code, 'Nyabugogo Taxi Park'      AS stop_name, 'Main western bus terminal'    AS stop_desc, -1.939720 AS stop_lat, 30.044440 AS stop_lon, 'ZONE_1' AS zone_id, 1 AS location_type, NULL     AS parent_station FROM dual UNION ALL
    SELECT 'ST_DTN' AS stop_id, 'KGL-002' AS stop_code, 'Downtown Bus Terminal'    AS stop_name, 'Central Business District hub' AS stop_desc, -1.948890 AS stop_lat, 30.059440 AS stop_lon, 'ZONE_1' AS zone_id, 1 AS location_type, NULL     AS parent_station FROM dual UNION ALL
    SELECT 'ST_RMR' AS stop_id, 'KGL-003' AS stop_code, 'Remera Taxi Park'         AS stop_name, 'Giporoso / Remera hub'        AS stop_desc, -1.959170 AS stop_lat, 30.112780 AS stop_lon, 'ZONE_2' AS zone_id, 1 AS location_type, NULL     AS parent_station FROM dual UNION ALL
    SELECT 'ST_KMR' AS stop_id, 'KGL-004' AS stop_code, 'Kimironko Bus Terminal'   AS stop_name, 'Kimironko market terminal'    AS stop_desc, -1.946940 AS stop_lat, 30.126390 AS stop_lon, 'ZONE_2' AS zone_id, 1 AS location_type, NULL     AS parent_station FROM dual UNION ALL
    SELECT 'ST_KCH' AS stop_id, 'KGL-005' AS stop_code, 'Kacyiru Ministries Stop'  AS stop_name, 'Boulevard de l Umuganda'      AS stop_desc, -1.943610 AS stop_lat, 30.085830 AS stop_lon, 'ZONE_1' AS zone_id, 0 AS location_type, 'ST_DTN' AS parent_station FROM dual UNION ALL
    SELECT 'ST_KNY' AS stop_id, 'KGL-006' AS stop_code, 'Kanombe Airport Junction' AS stop_name, 'Eastern airport corridor'     AS stop_desc, -1.968610 AS stop_lat, 30.139440 AS stop_lon, 'ZONE_3' AS zone_id, 0 AS location_type, 'ST_RMR' AS parent_station FROM dual UNION ALL
    SELECT 'ST_KKC' AS stop_id, 'KGL-007' AS stop_code, 'Kicukiro Centre'          AS stop_name, 'Sonatubes - Kicukiro line'    AS stop_desc, -1.988330 AS stop_lat, 30.103060 AS stop_lon, 'ZONE_2' AS zone_id, 0 AS location_type, NULL     AS parent_station FROM dual
) s
ON (t.stop_id = s.stop_id)
WHEN NOT MATCHED THEN
    INSERT (stop_id, stop_code, stop_name, stop_desc, stop_lat, stop_lon, zone_id, location_type, parent_station)
    VALUES (s.stop_id, TRIM(s.stop_code), TRIM(s.stop_name), s.stop_desc, s.stop_lat, s.stop_lon, s.zone_id, s.location_type, s.parent_station);

-- 3. PARENT: CALENDAR (Weekday and weekend Kigali transit service schedules)
MERGE INTO calendar t
USING (
    SELECT 'SRV_WKDAY' AS service_id, 1 AS mon, 1 AS tue, 1 AS wed, 1 AS thu, 1 AS fri, 0 AS sat, 0 AS sun, DATE '2026-01-01' AS start_date, DATE '2026-12-31' AS end_date FROM dual UNION ALL
    SELECT 'SRV_WKEND' AS service_id, 0 AS mon, 0 AS tue, 0 AS wed, 0 AS thu, 0 AS fri, 1 AS sat, 1 AS sun, DATE '2026-01-01' AS start_date, DATE '2026-12-31' AS end_date FROM dual
) s
ON (t.service_id = s.service_id)
WHEN NOT MATCHED THEN
    INSERT (service_id, monday, tuesday, wednesday, thursday, friday, saturday, sunday, start_date, end_date)
    VALUES (s.service_id, s.mon, s.tue, s.wed, s.thu, s.fri, s.sat, s.sun, s.start_date, s.end_date);

-- 4. CHILD OF AGENCY: ROUTES (Kigali bus corridors)
MERGE INTO routes t
USING (
    SELECT 'RT_101' AS route_id, 'KBS'  AS agency_id, '101' AS route_short_name, 'Nyabugogo - Downtown - Remera'      AS route_long_name, 3 AS route_type, '0066CC' AS route_color, 'FFFFFF' AS route_text_color, 'Y' AS is_active FROM dual UNION ALL
    SELECT 'RT_102' AS route_id, 'KBS'  AS agency_id, '102' AS route_short_name, 'Downtown - Kacyiru - Kimironko'     AS route_long_name, 3 AS route_type, '009933' AS route_color, 'FFFFFF' AS route_text_color, 'Y' AS is_active FROM dual UNION ALL
    SELECT 'RT_204' AS route_id, 'RFTC' AS agency_id, '204' AS route_short_name, 'Nyabugogo - Kicukiro Centre'        AS route_long_name, 3 AS route_type, 'CC6600' AS route_color, 'FFFFFF' AS route_text_color, 'Y' AS is_active FROM dual UNION ALL
    SELECT 'RT_305' AS route_id, 'RYL'  AS agency_id, '305' AS route_short_name, 'Remera - Kanombe Airport Junction'  AS route_long_name, 3 AS route_type, '800080' AS route_color, 'FFFFFF' AS route_text_color, 'Y' AS is_active FROM dual
) s
ON (t.route_id = s.route_id)
WHEN NOT MATCHED THEN
    INSERT (route_id, agency_id, route_short_name, route_long_name, route_type, route_color, route_text_color, is_active)
    VALUES (s.route_id, s.agency_id, TRIM(s.route_short_name), TRIM(s.route_long_name), s.route_type, s.route_color, s.route_text_color, s.is_active);

-- 5. CHILD OF AGENCY: FARE_ATTRIBUTES (RURA / Tap&Go RWF tariff tiers)
MERGE INTO fare_attributes t
USING (
    SELECT 'FARE_Z1'   AS fare_id, 'KBS'  AS agency_id, 250.00 AS price, 'RWF' AS currency_type, 1 AS payment_method, 0 AS transfers, NULL AS transfer_duration, DATE '2026-01-01' AS effective_from FROM dual UNION ALL
    SELECT 'FARE_Z2'   AS fare_id, 'KBS'  AS agency_id, 350.00 AS price, 'RWF' AS currency_type, 1 AS payment_method, 1 AS transfers, 3600 AS transfer_duration, DATE '2026-01-01' AS effective_from FROM dual UNION ALL
    SELECT 'FARE_RFTC' AS fare_id, 'RFTC' AS agency_id, 300.00 AS price, 'RWF' AS currency_type, 1 AS payment_method, 0 AS transfers, NULL AS transfer_duration, DATE '2026-01-01' AS effective_from FROM dual UNION ALL
    SELECT 'FARE_RYL'  AS fare_id, 'RYL'  AS agency_id, 400.00 AS price, 'RWF' AS currency_type, 1 AS payment_method, 0 AS transfers, NULL AS transfer_duration, DATE '2026-01-01' AS effective_from FROM dual
) s
ON (t.fare_id = s.fare_id)
WHEN NOT MATCHED THEN
    INSERT (fare_id, agency_id, price, currency_type, payment_method, transfers, transfer_duration, effective_from)
    VALUES (s.fare_id, s.agency_id, s.price, s.currency_type, s.payment_method, s.transfers, s.transfer_duration, s.effective_from);

-- 6. CHILD OF FARE_ATTRIBUTES & ROUTES: FARE_RULES
MERGE INTO fare_rules t
USING (
    SELECT 'FARE_Z2'   AS fare_id, 'RT_101' AS route_id, 'ZONE_1' AS origin_id, 'ZONE_2' AS destination_id, NULL AS contains_id FROM dual UNION ALL
    SELECT 'FARE_Z1'   AS fare_id, 'RT_102' AS route_id, 'ZONE_1' AS origin_id, 'ZONE_2' AS destination_id, NULL AS contains_id FROM dual UNION ALL
    SELECT 'FARE_RFTC' AS fare_id, 'RT_204' AS route_id, 'ZONE_1' AS origin_id, 'ZONE_2' AS destination_id, NULL AS contains_id FROM dual UNION ALL
    SELECT 'FARE_RYL'  AS fare_id, 'RT_305' AS route_id, 'ZONE_2' AS origin_id, 'ZONE_3' AS destination_id, NULL AS contains_id FROM dual
) s
ON (t.fare_id = s.fare_id AND t.route_id = s.route_id)
WHEN NOT MATCHED THEN
    INSERT (fare_id, route_id, origin_id, destination_id, contains_id)
    VALUES (s.fare_id, s.route_id, s.origin_id, s.destination_id, s.contains_id);

-- 7. CHILD OF ROUTES & CALENDAR: TRIPS
MERGE INTO trips t
USING (
    SELECT 'TRP_101_01' AS trip_id, 'RT_101' AS route_id, 'SRV_WKDAY' AS service_id, 'Remera via Downtown'     AS trip_headsign, 0 AS direction_id, 'BLK_01' AS block_id FROM dual UNION ALL
    SELECT 'TRP_101_02' AS trip_id, 'RT_101' AS route_id, 'SRV_WKDAY' AS service_id, 'Nyabugogo via Downtown'  AS trip_headsign, 1 AS direction_id, 'BLK_01' AS block_id FROM dual UNION ALL
    SELECT 'TRP_102_01' AS trip_id, 'RT_102' AS route_id, 'SRV_WKDAY' AS service_id, 'Kimironko via Kacyiru'   AS trip_headsign, 0 AS direction_id, 'BLK_02' AS block_id FROM dual UNION ALL
    SELECT 'TRP_204_01' AS trip_id, 'RT_204' AS route_id, 'SRV_WKDAY' AS service_id, 'Kicukiro Centre Express' AS trip_headsign, 0 AS direction_id, 'BLK_03' AS block_id FROM dual UNION ALL
    SELECT 'TRP_305_01' AS trip_id, 'RT_305' AS route_id, 'SRV_WKEND' AS service_id, 'Kanombe Airport'         AS trip_headsign, 0 AS direction_id, 'BLK_04' AS block_id FROM dual
) s
ON (t.trip_id = s.trip_id)
WHEN NOT MATCHED THEN
    INSERT (trip_id, route_id, service_id, trip_headsign, direction_id, block_id)
    VALUES (s.trip_id, s.route_id, s.service_id, s.trip_headsign, s.direction_id, s.block_id);

-- 8. CHILD OF TRIPS & STOPS: STOP_TIMES
MERGE INTO stop_times t
USING (
    SELECT 'TRP_101_01' AS trip_id, 1 AS stop_sequence, 'ST_NYB' AS stop_id, '06:30:00' AS arrival_time, '06:32:00' AS departure_time, 0.000  AS shape_dist_traveled FROM dual UNION ALL
    SELECT 'TRP_101_01' AS trip_id, 2 AS stop_sequence, 'ST_DTN' AS stop_id, '06:45:00' AS arrival_time, '06:47:00' AS departure_time, 3.200  AS shape_dist_traveled FROM dual UNION ALL
    SELECT 'TRP_101_01' AS trip_id, 3 AS stop_sequence, 'ST_RMR' AS stop_id, '07:12:00' AS arrival_time, '07:15:00' AS departure_time, 9.800  AS shape_dist_traveled FROM dual UNION ALL
    SELECT 'TRP_102_01' AS trip_id, 1 AS stop_sequence, 'ST_DTN' AS stop_id, '07:00:00' AS arrival_time, '07:02:00' AS departure_time, 0.000  AS shape_dist_traveled FROM dual UNION ALL
    SELECT 'TRP_102_01' AS trip_id, 2 AS stop_sequence, 'ST_KCH' AS stop_id, '07:15:00' AS arrival_time, '07:16:00' AS departure_time, 4.100  AS shape_dist_traveled FROM dual UNION ALL
    SELECT 'TRP_102_01' AS trip_id, 3 AS stop_sequence, 'ST_KMR' AS stop_id, '07:35:00' AS arrival_time, '07:38:00' AS departure_time, 8.900  AS shape_dist_traveled FROM dual UNION ALL
    SELECT 'TRP_204_01' AS trip_id, 1 AS stop_sequence, 'ST_NYB' AS stop_id, '07:10:00' AS arrival_time, '07:12:00' AS departure_time, 0.000  AS shape_dist_traveled FROM dual UNION ALL
    SELECT 'TRP_204_01' AS trip_id, 2 AS stop_sequence, 'ST_KKC' AS stop_id, '07:42:00' AS arrival_time, '07:45:00' AS departure_time, 10.400 AS shape_dist_traveled FROM dual UNION ALL
    SELECT 'TRP_305_01' AS trip_id, 1 AS stop_sequence, 'ST_RMR' AS stop_id, '08:00:00' AS arrival_time, '08:02:00' AS departure_time, 0.000  AS shape_dist_traveled FROM dual UNION ALL
    SELECT 'TRP_305_01' AS trip_id, 2 AS stop_sequence, 'ST_KNY' AS stop_id, '08:18:00' AS arrival_time, '08:20:00' AS departure_time, 4.600  AS shape_dist_traveled FROM dual
) s
ON (t.trip_id = s.trip_id AND t.stop_sequence = s.stop_sequence)
WHEN NOT MATCHED THEN
    INSERT (trip_id, stop_sequence, stop_id, arrival_time, departure_time, shape_dist_traveled)
    VALUES (s.trip_id, s.stop_sequence, s.stop_id, s.arrival_time, s.departure_time, s.shape_dist_traveled);

COMMIT;

-- Row count verification across all 8 tables
SELECT 'AGENCY'          AS table_name, COUNT(*) AS row_count FROM agency UNION ALL
SELECT 'STOPS'           AS table_name, COUNT(*) AS row_count FROM stops UNION ALL
SELECT 'CALENDAR'        AS table_name, COUNT(*) AS row_count FROM calendar UNION ALL
SELECT 'ROUTES'          AS table_name, COUNT(*) AS row_count FROM routes UNION ALL
SELECT 'FARE_ATTRIBUTES' AS table_name, COUNT(*) AS row_count FROM fare_attributes UNION ALL
SELECT 'FARE_RULES'      AS table_name, COUNT(*) AS row_count FROM fare_rules UNION ALL
SELECT 'TRIPS'           AS table_name, COUNT(*) AS row_count FROM trips UNION ALL
SELECT 'STOP_TIMES'      AS table_name, COUNT(*) AS row_count FROM stop_times;
