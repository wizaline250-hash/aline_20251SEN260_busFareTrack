/* =============================================================================
   Name:         Uwimana Aline
   Student ID:   20251SEN260
   Group:        B
   Project:      busFareTrack (Public Bus Trip and Fare/Revenue Monitor)
   PDB / Schema: b_20251sen260_aline_bft_db / ALINE_ADMIN
   Script:       tests/02_test_procedures.sql
   Purpose:      Tests for PRC_UPDATE_VEHICLE_STATUS, PRC_UPDATE_TARIFF, PRC_RESOLVE_ALERT. All data changes are rolled back; results stay in TEST_RESULTS.
   ============================================================================= */


SET SERVEROUTPUT ON
DECLARE
    v       VARCHAR2(100);
    v_stat  vehicles.status%TYPE;
    v_alert revenue_alerts.alert_id%TYPE;
BEGIN
    SAVEPOINT sp_proc_tests;
    -- ---- prc_update_vehicle_status (IN OUT parameter needs a variable) ----
    v_stat := 'out of service ';
    prc_update_vehicle_status(2, v_stat);
    prc_test_log('P01', 'status "out of service " normalised and returned in the IN OUT parameter', 'OUT_OF_SERVICE', v_stat);
    prc_test_log('P02', 'vehicle 2 stored status', 'OUT_OF_SERVICE', fn_test_q(q'[SELECT status FROM vehicles WHERE vehicle_id = 2]'));
    v_stat := 'BROKEN';
    BEGIN prc_update_vehicle_status(2, v_stat); v := 'no error'; EXCEPTION WHEN OTHERS THEN v := TO_CHAR(SQLCODE); END;
    prc_test_log('P03', 'invalid status BROKEN -> ORA-20006', '-20006', v);
    v_stat := 'IN_SERVICE';
    BEGIN prc_update_vehicle_status(99999, v_stat); v := 'no error'; EXCEPTION WHEN OTHERS THEN v := TO_CHAR(SQLCODE); END;
    prc_test_log('P04', 'unknown vehicle -> ORA-20005', '-20005', v);

    -- ---- prc_update_tariff (boundary = MAX_FARE_RWF = 1000) ----
    prc_update_tariff(0, 1000);
    prc_test_log('P05', 'price exactly at the cap (1000) is accepted', '1000', fn_test_q(q'[SELECT TO_CHAR(price) FROM fare_attributes WHERE fare_id = 0]'));
    BEGIN prc_update_tariff(0, 1001); v := 'no error'; EXCEPTION WHEN OTHERS THEN v := TO_CHAR(SQLCODE); END;
    prc_test_log('P06', 'price 1001 (one above cap) -> ORA-20010', '-20010', v);
    BEGIN prc_update_tariff(0, 0); v := 'no error'; EXCEPTION WHEN OTHERS THEN v := TO_CHAR(SQLCODE); END;
    prc_test_log('P07', 'price 0 -> ORA-20004', '-20004', v);
    BEGIN prc_update_tariff(99999, 300); v := 'no error'; EXCEPTION WHEN OTHERS THEN v := TO_CHAR(SQLCODE); END;
    prc_test_log('P08', 'unknown fare -> ORA-20009', '-20009', v);

    -- ---- prc_resolve_alert ----
    INSERT INTO revenue_alerts (alert_date, route_id, vehicle_id, expected_revenue_rwf, actual_revenue_rwf, shortfall_rwf)
    VALUES (DATE '2031-02-01', 101, 1, 1000, 500, 500) RETURNING alert_id INTO v_alert;
    prc_resolve_alert(v_alert, 'Validator replaced');
    prc_test_log('P09', 'alert resolved', 'RESOLVED', fn_test_q(q'[SELECT alert_status FROM revenue_alerts WHERE alert_id = ]' || v_alert));
    BEGIN prc_resolve_alert(v_alert, 'again'); v := 'no error'; EXCEPTION WHEN OTHERS THEN v := TO_CHAR(SQLCODE); END;
    prc_test_log('P10', 'resolving twice -> ORA-20008', '-20008', v);
    BEGIN prc_resolve_alert(-1, 'x'); v := 'no error'; EXCEPTION WHEN OTHERS THEN v := TO_CHAR(SQLCODE); END;
    prc_test_log('P11', 'unknown alert -> ORA-20007', '-20007', v);

    ROLLBACK TO sp_proc_tests;   -- data back to normal
END;
/
SELECT test_id, description, expected, actual, status FROM test_results WHERE test_id LIKE 'P%' ORDER BY test_id;
SELECT fare_id, price FROM fare_attributes WHERE fare_id = 0;     -- must be 220 again (proof of rollback)
