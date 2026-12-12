/* =============================================================================
   Name:         Uwimana Aline
   Student ID:   20251SEN260
   Group:        B
   Project:      busFareTrack (Public Bus Trip and Fare/Revenue Monitor)
   PDB / Schema: b_20251sen260_aline_bft_db / ALINE_ADMIN
   Script:       trace/02_trace_transaction_2.sql
   Purpose:      Task 5: SQL Trace of transaction 2 = set-based (ONE INSERT ... SELECT of the same 100 fares). Run as ALINE_ADMIN.
   ============================================================================= */


SET ECHO ON
SET SERVEROUTPUT ON
ALTER SESSION SET tracefile_identifier = 'BFT_TXN2';
EXEC DBMS_MONITOR.SESSION_TRACE_ENABLE(waits => TRUE, binds => FALSE);

INSERT INTO fare_transactions (run_id, fare_id, card_hash, validation_time, amount_rwf, payment_channel)
SELECT r.run_id, 0, 'TRACE2_' || LEVEL, SYSTIMESTAMP, 220, 'TAP_AND_GO'
FROM   (SELECT MIN(run_id) AS run_id FROM trip_runs WHERE run_status = 'COMPLETED' AND vehicle_id = 1) r
CONNECT BY LEVEL <= 100;
ROLLBACK;

EXEC DBMS_MONITOR.SESSION_TRACE_DISABLE;
SELECT value AS trace_file FROM v$diag_info WHERE name = 'Default Trace File';
-- tkprof <that_file>.trc trace/tkprof_txn2.txt sys=no sort=prsela,exeela,fchela
