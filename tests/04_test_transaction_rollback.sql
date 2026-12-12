/* =============================================================================
   Name:         Uwimana Aline
   Student ID:   20251SEN260
   Group:        B
   Project:      busFareTrack (Public Bus Trip and Fare/Revenue Monitor)
   PDB / Schema: b_20251sen260_aline_bft_db / ALINE_ADMIN
   Script:       tests/04_test_transaction_rollback.sql
   Purpose:      Testing question 5: a unit of work that fails part-way leaves the data unchanged.
   ============================================================================= */


SET SERVEROUTPUT ON
DECLARE
    v_before NUMBER; v_after NUMBER; v_txn NUMBER; v_run NUMBER; v VARCHAR2(40);
BEGIN
    SELECT COUNT(*) INTO v_before FROM fare_transactions;
    INSERT INTO trip_runs (trip_id, vehicle_id, run_date, run_status, expected_revenue_rwf)
    VALUES (24626201, 1, DATE '2031-03-01', 'ACTIVE', 1000) RETURNING run_id INTO v_run;
    COMMIT;                                              -- the run itself is committed; only the fares are the unit of work
    BEGIN
        pkg_bft_revenue.record_fare(v_run, 'TXN_A', 'TAP_AND_GO', v_txn);      -- 1 ok
        pkg_bft_revenue.record_fare(v_run, 'TXN_B', 'TAP_AND_GO', v_txn);      -- 2 ok
        pkg_bft_revenue.record_fare(-1,     'TXN_C', 'TAP_AND_GO', v_txn);     -- 3 FAILS (unknown run)
        COMMIT;
    EXCEPTION
        WHEN OTHERS THEN
            v := TO_CHAR(SQLCODE);
            ROLLBACK;                                    -- caller decides: undo the two fares that did succeed
    END;
    SELECT COUNT(*) INTO v_after FROM fare_transactions;
    prc_test_log('T01', 'failing 3rd fare raised ORA-20001', '-20001', v);
    prc_test_log('T02', 'row count unchanged after rollback (fails part-way = no change)', TO_CHAR(v_before), TO_CHAR(v_after));
    DELETE FROM trip_runs WHERE run_id = v_run; COMMIT;   -- remove the helper run
END;
/
SELECT test_id, description, expected, actual, status FROM test_results WHERE test_id LIKE 'T%' ORDER BY test_id;
SELECT status, COUNT(*) AS tests FROM test_results GROUP BY status;     -- all PASS
