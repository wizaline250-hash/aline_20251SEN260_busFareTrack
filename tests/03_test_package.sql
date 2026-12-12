/* =============================================================================
   Name:         Uwimana Aline
   Student ID:   20251SEN260
   Group:        B
   Project:      busFareTrack (Public Bus Trip and Fare/Revenue Monitor)
   PDB / Schema: b_20251sen260_aline_bft_db / ALINE_ADMIN
   Script:       tests/03_test_package.sql
   Purpose:      Tests for PKG_BFT_REVENUE.record_fare / close_day / get_* including boundaries (10 % and 30 % shortfall). Uses far-future runs and rolls everything back.
   ============================================================================= */


SET SERVEROUTPUT ON
DECLARE
    v      VARCHAR2(100);
    v_txn  fare_transactions.txn_id%TYPE;
    v_run  trip_runs.run_id%TYPE;
    v_run2 trip_runs.run_id%TYPE;
    v_alerts NUMBER;
    PROCEDURE new_run(p_trip NUMBER, p_veh NUMBER, p_date DATE, p_status VARCHAR2, p_exp NUMBER, p_id OUT NUMBER) IS
    BEGIN
        INSERT INTO trip_runs (trip_id, vehicle_id, run_date, run_status, expected_revenue_rwf)
        VALUES (p_trip, p_veh, p_date, p_status, p_exp) RETURNING run_id INTO p_id;
    END;
    PROCEDURE taps(p_run NUMBER, p_n NUMBER) IS
        t NUMBER;
    BEGIN
        FOR i IN 1 .. p_n LOOP pkg_bft_revenue.record_fare(p_run, 'TESTCARD' || p_run || '_' || i, 'TAP_AND_GO', t); END LOOP;
    END;
BEGIN
    SAVEPOINT sp_pkg_tests;
    -- trip 24626201 runs on route 101 (fare 220 RWF)
    new_run(24626201, 1, DATE '2031-01-02', 'ACTIVE', 1000, v_run);

    -- ---- record_fare: normal ----
    pkg_bft_revenue.record_fare(v_run, 'TESTCARD_A', 'tap and go', v_txn);
    prc_test_log('K01', 'record_fare returns a txn id', '1', CASE WHEN v_txn IS NOT NULL THEN '1' ELSE '0' END);
    prc_test_log('K02', 'amount comes from the tariff (route 101 = 220)', '220', fn_test_q(q'[SELECT TO_CHAR(amount_rwf) FROM fare_transactions WHERE txn_id = ]' || v_txn));
    prc_test_log('K03', 'channel "tap and go" stored as TAP_AND_GO', 'TAP_AND_GO', fn_test_q(q'[SELECT payment_channel FROM fare_transactions WHERE txn_id = ]' || v_txn));
    prc_test_log('K04', 'get_route_revenue(101, day) after one tap', '220', TO_CHAR(pkg_bft_revenue.get_route_revenue(101, DATE '2031-01-02')));
    prc_test_log('K05', 'get_expected_revenue(101, day)', '1000', TO_CHAR(pkg_bft_revenue.get_expected_revenue(101, DATE '2031-01-02')));

    -- ---- record_fare: invalid ----
    BEGIN pkg_bft_revenue.record_fare(-5, 'X', 'TAP_AND_GO', v_txn); v := 'no error'; EXCEPTION WHEN OTHERS THEN v := TO_CHAR(SQLCODE); END;
    prc_test_log('K06', 'unknown run -> ORA-20001', '-20001', v);
    BEGIN pkg_bft_revenue.record_fare(v_run, NULL, 'TAP_AND_GO', v_txn); v := 'no error'; EXCEPTION WHEN OTHERS THEN v := TO_CHAR(SQLCODE); END;
    prc_test_log('K07', 'missing card hash -> ORA-20004', '-20004', v);
    new_run(24626201, 7, DATE '2031-01-03', 'ACTIVE', 1000, v_run2);            -- vehicle 7 is in MAINTENANCE
    BEGIN pkg_bft_revenue.record_fare(v_run2, 'X', 'TAP_AND_GO', v_txn); v := 'no error'; EXCEPTION WHEN OTHERS THEN v := TO_CHAR(SQLCODE); END;
    prc_test_log('K08', 'bus in MAINTENANCE -> ORA-20002', '-20002', v);
    new_run(24626201, 1, DATE '2031-01-06', 'CANCELLED', 0, v_run2);
    BEGIN pkg_bft_revenue.record_fare(v_run2, 'X', 'TAP_AND_GO', v_txn); v := 'no error'; EXCEPTION WHEN OTHERS THEN v := TO_CHAR(SQLCODE); END;
    prc_test_log('K09', 'cancelled run -> ORA-20002', '-20002', v);

    -- ---- record_fare: boundary of MAX_FARE_RWF (fare is 220) ----
    UPDATE settings SET setting_value = '220' WHERE setting_key = 'MAX_FARE_RWF';
    pkg_bft_revenue.record_fare(v_run, 'TESTCARD_B', 'TAP_AND_GO', v_txn);
    prc_test_log('K10', 'fare exactly equal to the cap (220) is accepted', '1', CASE WHEN v_txn IS NOT NULL THEN '1' ELSE '0' END);
    UPDATE settings SET setting_value = '219' WHERE setting_key = 'MAX_FARE_RWF';
    BEGIN pkg_bft_revenue.record_fare(v_run, 'TESTCARD_C', 'TAP_AND_GO', v_txn); v := 'no error'; EXCEPTION WHEN OTHERS THEN v := TO_CHAR(SQLCODE); END;
    prc_test_log('K11', 'fare one RWF above the cap (219) -> ORA-20010', '-20010', v);
    UPDATE settings SET setting_value = '1000' WHERE setting_key = 'MAX_FARE_RWF';

    -- ---- close_day: 2 taps (440) vs expected 1000 = 56 % shortfall -> HIGH ----
    pkg_bft_revenue.close_day(DATE '2031-01-02', v_alerts);
    prc_test_log('K12', 'close_day raises one alert for the 56 % shortfall', '1', TO_CHAR(v_alerts));
    prc_test_log('K13', 'alert severity for 56 % is HIGH', 'HIGH', fn_test_q(q'[SELECT severity FROM revenue_alerts WHERE alert_date = DATE '2031-01-02' AND route_id = 101]'));
    prc_test_log('K14', 'day is closed', 'Y', fn_test_q(q'[SELECT is_closed FROM daily_revenue WHERE revenue_date = DATE '2031-01-02' AND route_id = 101]'));
    BEGIN pkg_bft_revenue.record_fare(v_run, 'TESTCARD_D', 'TAP_AND_GO', v_txn); v := 'no error'; EXCEPTION WHEN OTHERS THEN v := TO_CHAR(SQLCODE); END;
    prc_test_log('K15', 'tap after the day is closed -> ORA-20003', '-20003', v);
    BEGIN pkg_bft_revenue.close_day(DATE '2031-01-02', v_alerts); v := 'no error'; EXCEPTION WHEN OTHERS THEN v := TO_CHAR(SQLCODE); END;
    prc_test_log('K16', 'closing the same day twice -> ORA-20003', '-20003', v);
    BEGIN pkg_bft_revenue.close_day(DATE '2031-01-20', v_alerts); v := 'no error'; EXCEPTION WHEN OTHERS THEN v := TO_CHAR(SQLCODE); END;
    prc_test_log('K17', 'day with no runs -> ORA-20013', '-20013', v);

    -- ---- close_day boundaries: expected 2200, route fare 220 ----
    new_run(24626201, 1, DATE '2031-01-04', 'ACTIVE', 2200, v_run2); taps(v_run2, 9);     -- 1980 = exactly 10 % short
    pkg_bft_revenue.close_day(DATE '2031-01-04', v_alerts);
    prc_test_log('K18', 'exactly 10 % shortfall -> MEDIUM alert (boundary)', 'MEDIUM', fn_test_q(q'[SELECT severity FROM revenue_alerts WHERE alert_date = DATE '2031-01-04']'));
    new_run(24626201, 1, DATE '2031-01-05', 'ACTIVE', 2200, v_run2); taps(v_run2, 10);    -- 2200 = no shortfall
    pkg_bft_revenue.close_day(DATE '2031-01-05', v_alerts);
    prc_test_log('K19', 'no shortfall -> no alert', '0', TO_CHAR(v_alerts));
    new_run(24626201, 1, DATE '2031-01-07', 'ACTIVE', 2200, v_run2); taps(v_run2, 7);     -- 1540 = exactly 30 % short
    pkg_bft_revenue.close_day(DATE '2031-01-07', v_alerts);
    prc_test_log('K20', 'exactly 30 % shortfall -> HIGH alert (boundary)', 'HIGH', fn_test_q(q'[SELECT severity FROM revenue_alerts WHERE alert_date = DATE '2031-01-07']'));

    ROLLBACK TO sp_pkg_tests;
END;
/
SELECT test_id, description, expected, actual, status FROM test_results WHERE test_id LIKE 'K%' ORDER BY test_id;
SELECT COUNT(*) AS leftover_test_runs FROM trip_runs WHERE run_date >= DATE '2031-01-01';     -- must be 0
