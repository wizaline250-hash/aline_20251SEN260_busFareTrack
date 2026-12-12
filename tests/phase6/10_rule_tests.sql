/* =============================================================================
   Name:         Uwimana Aline
   Student ID:   20251SEN260
   Group:        B
   Project:      busFareTrack (Public Bus Trip and Fare/Revenue Monitor)
   PDB / Schema: b_20251sen260_aline_bft_db / ALINE_ADMIN
   Script:       tests/phase6/10_rule_tests.sql
   Purpose:      Phase VI tests: weekday INSERT/UPDATE/DELETE denied, weekend INSERT allowed, holiday INSERT denied - on any real day using test mode.
   ============================================================================= */


SET SERVEROUTPUT ON
SET ECHO ON

-- ---------- step 0 (as ALINE_ADMIN): turn test mode on ----------
CONNECT aline_admin/Aline@localhost:1521/b_20251sen260_aline_bft_db
UPDATE settings SET setting_value = 'Y' WHERE setting_key = 'TEST_MODE';
COMMIT;

-- ---------- run the tests as an employee (subject to the rule) ----------
CONNECT bft_employee/"Employee#2026"@localhost:1521/b_20251sen260_aline_bft_db
SELECT SYS_CONTEXT('USERENV','CON_NAME') AS pdb, SYS_CONTEXT('USERENV','SESSION_USER') AS db_user, SYSTIMESTAMP AS run_at FROM dual;
WHENEVER SQLERROR CONTINUE

PROMPT === T1 Thursday 2026-12-10 (weekday): INSERT, UPDATE, DELETE must all be DENIED (ORA-20100)
EXEC aline_admin.pkg_bft_calendar.set_test_date(DATE '2026-12-10');
INSERT INTO aline_admin.vehicles (agency_id, plate_number) VALUES (1, 'RAD WKDAY');
UPDATE aline_admin.vehicles SET capacity = 31 WHERE vehicle_id = 1;
DELETE FROM aline_admin.vehicles WHERE vehicle_id = 24;
PROMPT --- same rule through the compound trigger on fare_transactions
DELETE FROM aline_admin.fare_transactions WHERE txn_id = 1;

PROMPT === T2 Saturday 2026-12-12 (weekend, not a holiday): INSERT must be ALLOWED
EXEC aline_admin.pkg_bft_calendar.set_test_date(DATE '2026-12-12');
INSERT INTO aline_admin.vehicles (agency_id, plate_number) VALUES (1, 'RAD WKND1');
SELECT plate_number FROM aline_admin.vehicles WHERE plate_number = 'RAD WKND1';
ROLLBACK;

PROMPT === T3 Saturday 2026-12-26 (Boxing Day = holiday): INSERT must be DENIED (ORA-20101)
EXEC aline_admin.pkg_bft_calendar.set_test_date(DATE '2026-12-26');
INSERT INTO aline_admin.vehicles (agency_id, plate_number) VALUES (1, 'RAD HOLI1');

PROMPT === T4 Friday 2026-12-25 (holiday AND weekday): holiday message wins
EXEC aline_admin.pkg_bft_calendar.set_test_date(DATE '2026-12-25');
INSERT INTO aline_admin.vehicles (agency_id, plate_number) VALUES (1, 'RAD HOLI2');

PROMPT === T5 Year change: Friday 2027-01-01 (New Year) is denied, Sunday 2027-01-03 is allowed
EXEC aline_admin.pkg_bft_calendar.set_test_date(DATE '2027-01-01');
INSERT INTO aline_admin.vehicles (agency_id, plate_number) VALUES (1, 'RAD NY001');
EXEC aline_admin.pkg_bft_calendar.set_test_date(DATE '2027-01-03');
INSERT INTO aline_admin.vehicles (agency_id, plate_number) VALUES (1, 'RAD NY002');
ROLLBACK;

PROMPT === T6 Set-based change on weekend: compound trigger writes ONE summary audit row for many rows
EXEC aline_admin.pkg_bft_calendar.set_test_date(DATE '2026-12-12');
UPDATE aline_admin.fare_transactions SET txn_status = 'VALID' WHERE run_id = (SELECT MIN(run_id) FROM aline_admin.trip_runs);
ROLLBACK;

PROMPT === T7 Test mode off: the override is refused
CONNECT aline_admin/Aline@localhost:1521/b_20251sen260_aline_bft_db
UPDATE settings SET setting_value = 'N' WHERE setting_key = 'TEST_MODE';
COMMIT;
CONNECT bft_employee/"Employee#2026"@localhost:1521/b_20251sen260_aline_bft_db
EXEC aline_admin.pkg_bft_calendar.set_test_date(DATE '2026-12-12');       -- ORA-20110
