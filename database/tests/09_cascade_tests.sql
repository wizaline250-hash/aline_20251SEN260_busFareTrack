/* =============================================================================
   Name:         Uwimana Aline
   Student ID:   20251SEN260
   Group:        B
   Project:      busFareTrack (Public Bus Trip and Fare/Revenue Monitor)
   PDB / Schema: b_20251sen260_aline_bft_db / ALINE_ADMIN
   Script:       database/tests/09_cascade_tests.sql
   Purpose:      Task 4: demonstrate ON DELETE CASCADE, ON DELETE SET NULL and NO ACTION by deleting parent rows. Everything is rolled back.
   ============================================================================= */

SET ECHO ON
SET SERVEROUTPUT ON
WHENEVER SQLERROR CONTINUE
SELECT SYS_CONTEXT('USERENV','CON_NAME') AS pdb, SYS_CONTEXT('USERENV','SESSION_USER') AS db_user, SYSTIMESTAMP AS run_at FROM dual;

PROMPT === A. ON DELETE CASCADE (fk_stop_times_trips): deleting a trip deletes its stop times
SAVEPOINT sp_cascade;
INSERT INTO trips (trip_id, route_id, service_id, direction_id) VALUES (999999999, 101, 0, 0);
INSERT INTO stop_times (trip_id, stop_sequence, stop_id, arrival_time, departure_time) VALUES (999999999, 1, 24626187, '09:00:00', '09:01:00');
INSERT INTO stop_times (trip_id, stop_sequence, stop_id, arrival_time, departure_time) VALUES (999999999, 2, 24626202, '09:05:00', '09:06:00');
SELECT COUNT(*) AS stop_times_before FROM stop_times WHERE trip_id = 999999999;      -- 2
DELETE FROM trips WHERE trip_id = 999999999;
SELECT COUNT(*) AS stop_times_after  FROM stop_times WHERE trip_id = 999999999;      -- 0 : children deleted
ROLLBACK TO sp_cascade;

PROMPT === A2. ON DELETE CASCADE (fk_fare_rules_fare_attributes): deleting a fare deletes its rules
INSERT INTO fare_attributes (fare_id, price, payment_method, transfers, agency_id) VALUES (99999, 100, 0, 0, 1);
INSERT INTO fare_rules (fare_id, route_id) VALUES (99999, 101);
SELECT COUNT(*) AS rules_before FROM fare_rules WHERE fare_id = 99999;               -- 1
DELETE FROM fare_attributes WHERE fare_id = 99999;
SELECT COUNT(*) AS rules_after  FROM fare_rules WHERE fare_id = 99999;               -- 0
ROLLBACK;

PROMPT === B. ON DELETE SET NULL (fk_revenue_alerts_trip_runs): deleting a run keeps the alert but clears run_id
DECLARE
    v_run   trip_runs.run_id%TYPE;
    v_alert revenue_alerts.alert_id%TYPE;
    v_after revenue_alerts.run_id%TYPE;
BEGIN
    INSERT INTO trip_runs (trip_id, vehicle_id, run_date, run_status, expected_revenue_rwf)
    VALUES (24626201, 1, DATE '2030-01-01', 'SCHEDULED', 1000) RETURNING run_id INTO v_run;
    INSERT INTO revenue_alerts (alert_date, route_id, vehicle_id, run_id, expected_revenue_rwf, actual_revenue_rwf, shortfall_rwf)
    VALUES (DATE '2030-01-01', 101, 1, v_run, 1000, 400, 600) RETURNING alert_id INTO v_alert;
    DBMS_OUTPUT.PUT_LINE('alert ' || v_alert || ' points to run ' || v_run);
    DELETE FROM trip_runs WHERE run_id = v_run;
    SELECT run_id INTO v_after FROM revenue_alerts WHERE alert_id = v_alert;
    DBMS_OUTPUT.PUT_LINE('after deleting the run: alert still exists, run_id = ' || NVL(TO_CHAR(v_after), 'NULL'));
    ROLLBACK;
END;
/

PROMPT === C. NO ACTION (fk_routes_agency): deleting an agency that still owns routes is rejected (expect ORA-02292)
DELETE FROM agency WHERE agency_id = 1;
PROMPT === C2. NO ACTION (fk_fare_transactions_trip_runs): deleting a run that has fares is rejected (expect ORA-02292)
DELETE FROM trip_runs WHERE run_id = (SELECT MIN(run_id) FROM fare_transactions);
ROLLBACK;
