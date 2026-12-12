/* =============================================================================
   Name:         Uwimana Aline
   Student ID:   20251SEN260
   Group:        B
   Project:      busFareTrack (Public Bus Trip and Fare/Revenue Monitor)
   PDB / Schema: b_20251sen260_aline_bft_db / ALINE_ADMIN
   Script:       database/tests/08_constraint_tests.sql
   Purpose:      Task 3: one correctly rejected statement for every constraint type, with the Oracle error. Screenshot the output.
   ============================================================================= */

SET ECHO ON
SET SERVEROUTPUT ON
SELECT SYS_CONTEXT('USERENV','CON_NAME') AS pdb, SYS_CONTEXT('USERENV','SESSION_USER') AS db_user, SYSTIMESTAMP AS run_at FROM dual;
WHENEVER SQLERROR CONTINUE

PROMPT === 1. PRIMARY KEY: duplicate agency_id 1  (expect ORA-00001 ... PK_AGENCY)
INSERT INTO agency (agency_id, agency_name) VALUES (1, 'Duplicate Id Test');

PROMPT === 2. UNIQUE: second bus with an existing plate (expect ORA-00001 ... UQ_VEHICLES_PLATE_NUMBER)
INSERT INTO vehicles (agency_id, plate_number) SELECT agency_id, plate_number FROM vehicles WHERE vehicle_id = 1;

PROMPT === 3. FOREIGN KEY: route for an agency that does not exist (expect ORA-02291 ... FK_ROUTES_AGENCY)
INSERT INTO routes (route_id, agency_id, route_short_name, route_long_name) VALUES (99999, 77, 'X1', 'Orphan route');

PROMPT === 4. NOT NULL: stop without a name (expect ORA-01400 ... NN_STOPS_STOP_NAME)
INSERT INTO stops (stop_id, stop_name, stop_lat, stop_lon) VALUES (1, NULL, -1.95, 30.06);

PROMPT === 5. CHECK on INSERT: negative fare (expect ORA-02290 ... CK_FARE_ATTRIBUTES_PRICE)
INSERT INTO fare_attributes (fare_id, price, payment_method, transfers, agency_id) VALUES (9999, -150, 0, 0, 1);

PROMPT === 6. CHECK on UPDATE: stop moved outside Kigali (expect ORA-02290 ... CK_STOPS_STOP_LAT)
UPDATE stops SET stop_lat = 10.5 WHERE stop_id = (SELECT MIN(stop_id) FROM stops);

PROMPT === 7. CHECK (date rule): calendar that ends before it starts (expect ORA-02290 ... CK_CALENDAR_END_DATE)
INSERT INTO calendar VALUES (9, 1,1,1,1,1,0,0, DATE '2026-12-31', DATE '2026-01-01');

PROMPT === 8. DEFAULT: insert without optional columns - defaults are applied, then rolled back
INSERT INTO vehicles (agency_id, plate_number) VALUES (1, 'RAD DEF1');
SELECT plate_number, capacity, status, created_at FROM vehicles WHERE plate_number = 'RAD DEF1';   -- capacity 30, status IN_SERVICE
ROLLBACK;

PROMPT === constraint status (all must be ENABLED / VALIDATED)
SELECT constraint_type, status, validated, COUNT(*) AS how_many
FROM   user_constraints WHERE table_name IN ('AGENCY','CALENDAR','ROUTES','STOPS','FARE_ATTRIBUTES','FARE_RULES','TRIPS','STOP_TIMES','FREQUENCIES','VEHICLES','TRIP_RUNS','FARE_TRANSACTIONS','DAILY_REVENUE','REVENUE_ALERTS','AUDIT_LOG','HOLIDAYS','SETTINGS')
GROUP  BY constraint_type, status, validated ORDER BY constraint_type;
