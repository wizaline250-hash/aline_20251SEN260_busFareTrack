/* =============================================================================
   Name:         Uwimana Aline
   Student ID:   20251SEN260
   Group:        B
   Project:      busFareTrack (Public Bus Trip and Fare/Revenue Monitor)
   PDB / Schema: b_20251sen260_aline_bft_db / ALINE_ADMIN
   Script:       database/dml/06_clean.sql
   Purpose:      Task 8: clean the staging data (trim, merge spelling variants, remove duplicates, quarantine orphans) and record rows changed per step in CLEANING_LOG.
   ============================================================================= */
SET ECHO ON
SET SERVEROUTPUT ON
ALTER SESSION SET NLS_NUMERIC_CHARACTERS = '.,';
TRUNCATE TABLE cleaning_log;
TRUNCATE TABLE stg_rejects;

DECLARE
    v_step NUMBER := 0;
    PROCEDURE log_step(p_table VARCHAR2, p_desc VARCHAR2, p_rows NUMBER) IS
    BEGIN
        v_step := v_step + 1;
        INSERT INTO cleaning_log (step_no, table_name, step_desc, rows_changed) VALUES (v_step, p_table, p_desc, p_rows);
        DBMS_OUTPUT.PUT_LINE(LPAD(v_step, 2) || '. ' || RPAD(p_table, 22) || RPAD(p_desc, 75) || p_rows);
    END;
BEGIN
    -- ---------- A. TRIM ----------
    UPDATE stg_agency SET agency_name = TRIM(agency_name) WHERE agency_name <> TRIM(agency_name);
    log_step('stg_agency', 'Trim leading/trailing spaces in agency_name', SQL%ROWCOUNT);
    UPDATE stg_routes SET route_short_name = TRIM(route_short_name), route_long_name = TRIM(route_long_name), route_desc = TRIM(route_desc)
     WHERE route_short_name <> TRIM(route_short_name) OR route_long_name <> TRIM(route_long_name) OR route_desc <> TRIM(route_desc);
    log_step('stg_routes', 'Trim spaces in route names and description', SQL%ROWCOUNT);
    UPDATE stg_stops SET stop_name = TRIM(stop_name) WHERE stop_name <> TRIM(stop_name);
    log_step('stg_stops', 'Trim spaces in stop_name', SQL%ROWCOUNT);

    -- ---------- B. MISSING VALUES ----------
    UPDATE stg_agency SET agency_timezone = 'Africa/Kigali' WHERE TRIM(agency_timezone) IS NULL;
    log_step('stg_agency', 'Blank agency_timezone replaced by Africa/Kigali', SQL%ROWCOUNT);
    UPDATE stg_routes SET route_desc = NULL WHERE route_desc IS NOT NULL AND TRIM(route_desc) IS NULL;
    log_step('stg_routes', 'Empty-string route_desc turned into NULL', SQL%ROWCOUNT);

    -- ---------- C. LINE BREAKS ----------
    -- the break is a word-wrap inside the text ("Taxi \nPark"), so it becomes ONE space, not a separator
    UPDATE stg_routes SET route_desc = TRIM(REGEXP_REPLACE(REGEXP_REPLACE(route_desc, '[' || CHR(13) || CHR(10) || ']+', ' '), ' {2,}', ' '))
     WHERE REGEXP_LIKE(route_desc, '[' || CHR(13) || CHR(10) || ']');
    log_step('stg_routes', 'Line breaks inside route_desc replaced by a space', SQL%ROWCOUNT);

    -- ---------- D. PLACEHOLDER + SPELLING VARIANTS (stops) ----------
    UPDATE stg_stops SET is_named = 'Y';
    UPDATE stg_stops SET is_named = 'N', stop_name = 'Unnamed stop ' || stop_id WHERE LOWER(stop_name) = 'unknown';
    log_step('stg_stops', 'Placeholder name "Unknown" -> "Unnamed stop <id>", is_named = N', SQL%ROWCOUNT);
    DECLARE v_before NUMBER; v_after NUMBER;
    BEGIN
        SELECT COUNT(DISTINCT stop_name) INTO v_before FROM stg_stops WHERE is_named = 'Y';
        UPDATE stg_stops SET stop_name = INITCAP(stop_name) WHERE is_named = 'Y' AND stop_name <> INITCAP(stop_name);
        log_step('stg_stops', 'Stop names standardised to Initcap (case variants merged)', SQL%ROWCOUNT);
        SELECT COUNT(DISTINCT stop_name) INTO v_after FROM stg_stops WHERE is_named = 'Y';
        log_step('stg_stops', 'Distinct named spellings removed by the merge (' || v_before || ' -> ' || v_after || ')', v_before - v_after);
    END;

    -- ---------- E. OPERATIONAL DATA (simulated validations) ----------
    UPDATE stg_fare_transactions SET card_hash = TRIM(card_hash) WHERE card_hash <> TRIM(card_hash);
    log_step('stg_fare_transactions', 'Trim padded card_hash', SQL%ROWCOUNT);
    UPDATE stg_fare_transactions SET payment_channel = UPPER(REPLACE(REPLACE(TRIM(payment_channel), '&', '_AND_'), ' ', '_'))
     WHERE payment_channel <> UPPER(REPLACE(REPLACE(TRIM(payment_channel), '&', '_AND_'), ' ', '_'));
    log_step('stg_fare_transactions', 'Channel spellings (Tap&Go, "TAP AND GO", trailing space) -> TAP_AND_GO', SQL%ROWCOUNT);

    -- ---------- F. DUPLICATES ----------
    DELETE FROM stg_fare_transactions WHERE ROWID IN (
        SELECT rid FROM (SELECT ROWID rid, ROW_NUMBER() OVER (PARTITION BY run_id, card_hash, validation_time, amount_rwf ORDER BY TO_NUMBER(txn_id)) rn FROM stg_fare_transactions) WHERE rn > 1);
    log_step('stg_fare_transactions', 'Duplicate taps (same run, card, time, amount) removed', SQL%ROWCOUNT);
    DELETE FROM stg_fare_rules WHERE ROWID IN (
        SELECT rid FROM (SELECT ROWID rid, ROW_NUMBER() OVER (PARTITION BY fare_id, route_id ORDER BY load_row) rn FROM stg_fare_rules) WHERE rn > 1);
    log_step('stg_fare_rules', 'Duplicate (fare_id, route_id) rows removed', SQL%ROWCOUNT);
    DELETE FROM stg_stops WHERE ROWID IN (
        SELECT rid FROM (SELECT ROWID rid, ROW_NUMBER() OVER (PARTITION BY stop_id ORDER BY load_row) rn FROM stg_stops) WHERE rn > 1);
    log_step('stg_stops', 'Duplicate stop_id rows removed', SQL%ROWCOUNT);
    DELETE FROM stg_stop_times WHERE ROWID IN (
        SELECT rid FROM (SELECT ROWID rid, ROW_NUMBER() OVER (PARTITION BY trip_id, stop_sequence ORDER BY load_row) rn FROM stg_stop_times) WHERE rn > 1);
    log_step('stg_stop_times', 'Duplicate (trip_id, stop_sequence) rows removed', SQL%ROWCOUNT);

    -- ---------- G. ORPHAN ROWS (quarantined, not silently deleted) ----------
    INSERT INTO stg_rejects (source_table, reject_reason, row_text)
    SELECT 'stg_fare_rules', 'route_id not found in routes.txt', fare_id || ',' || route_id FROM stg_fare_rules
     WHERE route_id NOT IN (SELECT route_id FROM stg_routes);
    DELETE FROM stg_fare_rules WHERE route_id NOT IN (SELECT route_id FROM stg_routes);
    log_step('stg_fare_rules', 'Orphan rules (route not in routes.txt) moved to stg_rejects', SQL%ROWCOUNT);

    -- ---------- H. TYPE CONVERSION CHECK (should all be 0) ----------
    DECLARE v NUMBER;
    BEGIN
        SELECT COUNT(*) INTO v FROM stg_stops WHERE VALIDATE_CONVERSION(stop_lat AS NUMBER) = 0 OR VALIDATE_CONVERSION(stop_lon AS NUMBER) = 0 OR VALIDATE_CONVERSION(stop_id AS NUMBER) = 0;
        log_step('stg_stops', 'Rows whose id/lat/lon cannot convert to NUMBER (expect 0)', v);
        SELECT COUNT(*) INTO v FROM stg_calendar WHERE VALIDATE_CONVERSION(start_date AS DATE, 'YYYYMMDD') = 0 OR VALIDATE_CONVERSION(end_date AS DATE, 'YYYYMMDD') = 0;
        log_step('stg_calendar', 'Rows whose dates cannot convert to DATE (expect 0)', v);
        SELECT COUNT(*) INTO v FROM stg_fare_attributes WHERE VALIDATE_CONVERSION(price AS NUMBER) = 0;
        log_step('stg_fare_attributes', 'Rows whose price cannot convert to NUMBER (expect 0)', v);
        SELECT COUNT(*) INTO v FROM stg_fare_transactions WHERE VALIDATE_CONVERSION(validation_time AS TIMESTAMP, 'YYYY-MM-DD HH24:MI:SS') = 0 OR VALIDATE_CONVERSION(amount_rwf AS NUMBER) = 0;
        log_step('stg_fare_transactions', 'Rows whose time/amount cannot convert (expect 0)', v);
    END;
    COMMIT;
END;
/
COLUMN step_desc FORMAT A80
SELECT step_no, table_name, step_desc, rows_changed FROM cleaning_log ORDER BY step_no;
SELECT source_table, reject_reason, row_text FROM stg_rejects ORDER BY row_text;
