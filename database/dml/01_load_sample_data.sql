-- =============================================================================
-- File:    database/dml/01_load_sample_data.sql
-- Purpose: Seed parent/trip records aligned with Kigali Tap&Go & SUNT structure
-- =============================================================================

SET SERVEROUTPUT ON;

MERGE INTO operators t
USING (
    SELECT 'OP_KBS'  AS operator_id, 'Kigali Bus Services' AS operator_name, '+250788300101' AS contact_phone, 'Y' AS is_active FROM dual UNION ALL
    SELECT 'OP_RFTC' AS operator_id, 'RFTC Express'        AS operator_name, '+250788300202' AS contact_phone, 'Y' AS is_active FROM dual UNION ALL
    SELECT 'OP_RYL'  AS operator_id, 'Royal Transit'       AS operator_name, '+250788300303' AS contact_phone, 'Y' AS is_active FROM dual
) s ON (t.operator_id = s.operator_id)
WHEN NOT MATCHED THEN
    INSERT (operator_id, operator_name, contact_phone, is_active)
    VALUES (s.operator_id, s.operator_name, s.contact_phone, s.is_active);

MERGE INTO routes t
USING (
    SELECT 'RT_101_O' AS route_id, 'OP_KBS'  AS operator_id, '101' AS route_code, 'Nyabugogo - Downtown - Remera' AS route_name, 'OUTBOUND' AS direction, 350.00 AS base_fare_rwf, 6 AS expected_trips FROM dual UNION ALL
    SELECT 'RT_102_O' AS route_id, 'OP_KBS'  AS operator_id, '102' AS route_code, 'Downtown - Kacyiru - Kimironko' AS route_name, 'OUTBOUND' AS direction, 250.00 AS base_fare_rwf, 6 AS expected_trips FROM dual UNION ALL
    SELECT 'RT_204_O' AS route_id, 'OP_RFTC' AS operator_id, '204' AS route_code, 'Nyabugogo - Kicukiro Centre'    AS route_name, 'OUTBOUND' AS direction, 300.00 AS base_fare_rwf, 5 AS expected_trips FROM dual
) s ON (t.route_id = s.route_id)
WHEN NOT MATCHED THEN
    INSERT (route_id, operator_id, route_code, route_name, direction, base_fare_rwf, expected_trips)
    VALUES (s.route_id, s.operator_id, s.route_code, s.route_name, s.direction, s.base_fare_rwf, s.expected_trips);

MERGE INTO vehicles t
USING (
    SELECT 'VEH_01' AS vehicle_id, 'OP_KBS'  AS operator_id, 'RAD-401A' AS plate_number, 32 AS capacity, 'IN_SERVICE'     AS status FROM dual UNION ALL
    SELECT 'VEH_02' AS vehicle_id, 'OP_KBS'  AS operator_id, 'RAD-402B' AS plate_number, 32 AS capacity, 'IN_SERVICE'     AS status FROM dual UNION ALL
    SELECT 'VEH_03' AS vehicle_id, 'OP_RFTC' AS operator_id, 'RAD-509C' AS plate_number, 28 AS capacity, 'MAINTENANCE'    AS status FROM dual
) s ON (t.vehicle_id = s.vehicle_id)
WHEN NOT MATCHED THEN
    INSERT (vehicle_id, operator_id, plate_number, capacity, status)
    VALUES (s.vehicle_id, s.operator_id, s.plate_number, s.capacity, s.status);

MERGE INTO trips t
USING (
    SELECT 'TRP_101_01' AS trip_id, 'RT_101_O' AS route_id, 'VEH_01' AS vehicle_id, DATE '2026-12-10' AS trip_date, TO_TIMESTAMP('2026-12-10 07:00:00', 'YYYY-MM-DD HH24:MI:SS') AS scheduled_start, TO_TIMESTAMP('2026-12-10 07:45:00', 'YYYY-MM-DD HH24:MI:SS') AS scheduled_end, 1400.00 AS expected_fare_rwf, 'ACTIVE' AS trip_status FROM dual UNION ALL
    SELECT 'TRP_102_01' AS trip_id, 'RT_102_O' AS route_id, 'VEH_02' AS vehicle_id, DATE '2026-12-10' AS trip_date, TO_TIMESTAMP('2026-12-10 08:00:00', 'YYYY-MM-DD HH24:MI:SS') AS scheduled_start, TO_TIMESTAMP('2026-12-10 08:40:00', 'YYYY-MM-DD HH24:MI:SS') AS scheduled_end, 1000.00 AS expected_fare_rwf, 'ACTIVE' AS trip_status FROM dual
) s ON (t.trip_id = s.trip_id)
WHEN NOT MATCHED THEN
    INSERT (trip_id, route_id, vehicle_id, trip_date, scheduled_start, scheduled_end, expected_fare_rwf, trip_status)
    VALUES (s.trip_id, s.route_id, s.vehicle_id, s.trip_date, s.scheduled_start, s.scheduled_end, s.expected_fare_rwf, s.trip_status);

COMMIT;

SELECT 'OPERATORS' AS tbl, COUNT(*) AS cnt FROM operators UNION ALL
SELECT 'ROUTES', COUNT(*) FROM routes UNION ALL
SELECT 'VEHICLES', COUNT(*) FROM vehicles UNION ALL
SELECT 'TRIPS', COUNT(*) FROM trips;
