/* =============================================================================
   Name:         Uwimana Aline
   Student ID:   20251SEN260
   Group:        B
   Project:      busFareTrack (Public Bus Trip and Fare/Revenue Monitor)
   PDB / Schema: b_20251sen260_aline_bft_db / ALINE_ADMIN
   Script:       trace/01_trace_transaction_1.sql
   Purpose:      Task 5: SQL Trace of transaction 1 = row-by-row (100 calls of PKG_BFT_REVENUE.record_fare). Run as ALINE_ADMIN.
   ============================================================================= */


SET ECHO ON
SET SERVEROUTPUT ON
ALTER SESSION SET tracefile_identifier = 'BFT_TXN1';
EXEC DBMS_MONITOR.SESSION_TRACE_ENABLE(waits => TRUE, binds => FALSE);

DECLARE
    v_run NUMBER; v_txn NUMBER;
BEGIN
    SELECT MIN(tr.run_id) INTO v_run FROM trip_runs tr WHERE tr.run_status = 'COMPLETED' AND tr.vehicle_id = 1;
    FOR i IN 1 .. 100 LOOP
        pkg_bft_revenue.record_fare(v_run, 'TRACE1_' || i, 'TAP_AND_GO', v_txn);
    END LOOP;
    ROLLBACK;                                   -- nothing is kept
END;
/
EXEC DBMS_MONITOR.SESSION_TRACE_DISABLE;
SELECT value AS trace_file FROM v$diag_info WHERE name = 'Default Trace File';
-- Next: copy the file shown above (it contains BFT_TXN1 in its name) and run, in a command prompt:
--   tkprof <that_file>.trc trace/tkprof_txn1.txt sys=no sort=prsela,exeela,fchela
