-- =============================================================================
-- File:    database/tests/test_bus_revenue_pkg.sql
-- Purpose: Test valid fares, inactive vehicle block, close_day alerts, and audit_log
-- =============================================================================

SET SERVEROUTPUT ON;

BEGIN
    -- 1. Valid Tap&Go fare validation on TRP_101_01 (expected 1400 RWF)
    bus_revenue_pkg.record_fare('TRP_101_01', 'HASH_CARD_001', 350.00, 'TAP_AND_GO');
    bus_revenue_pkg.record_fare('TRP_101_01', 'HASH_CARD_002', 350.00, 'TAP_AND_GO');

    -- 2. Blocked invalid amount
    BEGIN
        bus_revenue_pkg.record_fare('TRP_101_01', 'HASH_CARD_003', -50.00, 'TAP_AND_GO');
    EXCEPTION
        WHEN OTHERS THEN
            DBMS_OUTPUT.PUT_LINE('EXPECTED BLOCK (INVALID AMOUNT): ' || SQLERRM);
    END;

    -- 3. Close day for 2026-12-10 -> triggers revenue alert on shortfall (700 < 1400)
    bus_revenue_pkg.close_day(DATE '2026-12-10');

    -- 4. Attempt insert after day close -> blocked by closed-day guard
    BEGIN
        bus_revenue_pkg.record_fare('TRP_101_01', 'HASH_CARD_004', 350.00, 'TAP_AND_GO');
    EXCEPTION
        WHEN OTHERS THEN
            DBMS_OUTPUT.PUT_LINE('EXPECTED BLOCK (CLOSED DAY): ' || SQLERRM);
    END;

    DBMS_OUTPUT.PUT_LINE('RT_101_O Actual Revenue: ' || bus_revenue_pkg.get_route_revenue('RT_101_O', DATE '2026-12-10'));
    DBMS_OUTPUT.PUT_LINE('RT_101_O Expected Revenue: ' || bus_revenue_pkg.get_expected_revenue('RT_101_O', DATE '2026-12-10'));
END;
/

SELECT revenue_id, revenue_date, route_id, vehicle_id, expected_revenue_rwf, actual_revenue_rwf, variance_rwf, is_closed FROM daily_revenue ORDER BY revenue_id;
SELECT alert_id, alert_date, route_id, vehicle_id, shortfall_rwf, severity, alert_status FROM revenue_alerts ORDER BY alert_id;
SELECT audit_id, object_name, action_type, target_key, was_allowed, detail_message FROM audit_log ORDER BY audit_id;
