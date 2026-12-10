-- =============================================================================
-- Project: busFareTrack (Kigali Transit & Bus Fare Monitoring System)
-- PDB:     b_20251sen260_aline_bft_db
-- Schema:  ALINE_ADMIN
-- File:    database/tests/test_constraints.sql
-- Purpose: Automated validation of PK, FK, CHECK, UNIQUE & CASCADE rules
-- =============================================================================

SET SERVEROUTPUT ON;

DECLARE
    v_count NUMBER;
BEGIN
    DBMS_OUTPUT.PUT_LINE('=== STARTING CONSTRAINT & REFERENTIAL INTEGRITY TESTS ===');

    -- TEST 1: Primary Key Violation (Duplicate agency_id)
    BEGIN
        INSERT INTO agency (agency_id, agency_name, agency_url)
        VALUES ('KBS', 'Duplicate Agency Test', 'https://example.rw');
        DBMS_OUTPUT.PUT_LINE('TEST 1 [FAIL]: Duplicate PK was allowed!');
    EXCEPTION
        WHEN DUP_VAL_ON_INDEX THEN
            DBMS_OUTPUT.PUT_LINE('TEST 1 [PASS]: PK_AGENCY blocked duplicate agency_id (ORA-00001).');
    END;

    -- TEST 2: Foreign Key Violation (Orphan route referencing unknown agency)
    BEGIN
        INSERT INTO routes (route_id, agency_id, route_short_name, route_long_name)
        VALUES ('RT_BAD', 'NON_EXISTENT_OP', '999', 'Invalid Operator Route');
        DBMS_OUTPUT.PUT_LINE('TEST 2 [FAIL]: Orphan FK route was allowed!');
    EXCEPTION
        WHEN OTHERS THEN
            DBMS_OUTPUT.PUT_LINE('TEST 2 [PASS]: FK_ROUTES_AGENCY blocked orphan agency_id (' || SQLCODE || ').');
    END;

    -- TEST 3: Check Constraint Violation (Negative RWF fare price)
    BEGIN
        INSERT INTO fare_attributes (fare_id, agency_id, price, currency_type)
        VALUES ('FARE_NEG', 'KBS', -150.00, 'RWF');
        DBMS_OUTPUT.PUT_LINE('TEST 3 [FAIL]: Negative fare price was allowed!');
    EXCEPTION
        WHEN OTHERS THEN
            DBMS_OUTPUT.PUT_LINE('TEST 3 [PASS]: CK_FARE_PRICE blocked negative fare (' || SQLCODE || ').');
    END;

    -- TEST 4: Check Constraint Violation (Coordinates outside Kigali bounding box)
    BEGIN
        INSERT INTO stops (stop_id, stop_name, stop_lat, stop_lon)
        VALUES ('ST_OUT', 'Outside Kigali Stop', 10.500000, 45.100000);
        DBMS_OUTPUT.PUT_LINE('TEST 4 [FAIL]: Out-of-bounds Kigali coordinates allowed!');
    EXCEPTION
        WHEN OTHERS THEN
            DBMS_OUTPUT.PUT_LINE('TEST 4 [PASS]: CK_STOPS_LAT/LON blocked invalid coordinates (' || SQLCODE || ').');
    END;

    -- TEST 5: ON DELETE CASCADE Verification (Deleting parent trip cascades to stop_times)
    SAVEPOINT before_cascade_test;

    INSERT INTO trips (trip_id, route_id, service_id, trip_headsign, direction_id)
    VALUES ('TRP_TMP_TEST', 'RT_101', 'SRV_WKDAY', 'Temporary Test Trip', 0);

    INSERT INTO stop_times (trip_id, stop_sequence, stop_id, arrival_time, departure_time)
    VALUES ('TRP_TMP_TEST', 1, 'ST_NYB', '09:00:00', '09:01:00');

    DELETE FROM trips WHERE trip_id = 'TRP_TMP_TEST';

    SELECT COUNT(*) INTO v_count FROM stop_times WHERE trip_id = 'TRP_TMP_TEST';
    IF v_count = 0 THEN
        DBMS_OUTPUT.PUT_LINE('TEST 5 [PASS]: FK_STOP_TIMES_TRIP ON DELETE CASCADE removed child stop_times.');
    ELSE
        DBMS_OUTPUT.PUT_LINE('TEST 5 [FAIL]: Child stop_times rows remained after parent trip deletion.');
    END IF;

    ROLLBACK TO before_cascade_test;
    DBMS_OUTPUT.PUT_LINE('=== ALL CONSTRAINT TESTS COMPLETED CLEANLY ===');
END;
/
