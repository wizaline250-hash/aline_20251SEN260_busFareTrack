-- =============================================================================
-- Project: BusFareTrack (Public Bus Trip and Fare/Revenue Monitor)
-- File:    queries/apex_dashboard_queries.sql
-- Purpose: SQL region queries for Oracle APEX dashboard (Route Revenue,
--          Trips per Bus, and Open Revenue Alerts)
-- =============================================================================

-- Region 1: KPI Cards (Total Actual Revenue, Total Shortfall, Open Alerts)
SELECT NVL(SUM(actual_revenue_rwf), 0)   AS total_actual_rwf,
       NVL(SUM(expected_revenue_rwf), 0) AS total_expected_rwf,
       NVL(SUM(variance_rwf), 0)         AS net_variance_rwf
FROM daily_revenue;

SELECT COUNT(*)                        AS open_alerts_count,
       NVL(SUM(shortfall_rwf), 0)      AS open_shortfall_rwf
FROM revenue_alerts
WHERE alert_status = 'OPEN';

-- Region 2: Chart / Report - Revenue by Route and Day
SELECT dr.revenue_date,
       rt.route_code,
       rt.route_name,
       op.operator_name,
       dr.expected_revenue_rwf,
       dr.actual_revenue_rwf,
       dr.variance_rwf,
       dr.is_closed
FROM daily_revenue dr
JOIN routes rt ON dr.route_id = rt.route_id
JOIN operators op ON rt.operator_id = op.operator_id
ORDER BY dr.revenue_date DESC, rt.route_code;

-- Region 3: Report / Chart - Trips and Fare Validations per Bus
SELECT v.vehicle_id,
       v.plate_number,
       v.status AS vehicle_status,
       op.operator_name,
       COUNT(DISTINCT tr.trip_id) AS trip_count,
       COUNT(ft.txn_id)           AS fare_validations,
       NVL(SUM(CASE WHEN ft.txn_status = 'VALID' THEN ft.fare_amount_rwf ELSE 0 END), 0) AS collected_rwf
FROM vehicles v
JOIN operators op ON v.operator_id = op.operator_id
LEFT JOIN trips tr ON tr.vehicle_id = v.vehicle_id
LEFT JOIN fare_transactions ft ON ft.trip_id = tr.trip_id
GROUP BY v.vehicle_id, v.plate_number, v.status, op.operator_name
ORDER BY v.vehicle_id;

-- Region 4: Interactive Report - Open Revenue Alerts
SELECT ra.alert_id,
       ra.alert_date,
       rt.route_code,
       rt.route_name,
       ra.vehicle_id,
       ra.expected_revenue_rwf,
       ra.actual_revenue_rwf,
       ra.shortfall_rwf,
       ra.severity,
       ra.alert_status,
       ra.notes
FROM revenue_alerts ra
JOIN routes rt ON ra.route_id = rt.route_id
WHERE ra.alert_status IN ('OPEN', 'INVESTIGATING')
ORDER BY ra.shortfall_rwf DESC, ra.alert_date DESC;
