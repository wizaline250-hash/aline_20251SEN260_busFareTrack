/* =============================================================================
   Name:         Uwimana Aline
   Student ID:   20251SEN260
   Group:        B
   Project:      busFareTrack (Public Bus Trip and Fare/Revenue Monitor)
   PDB / Schema: b_20251sen260_aline_bft_db / ALINE_ADMIN
   Script:       plsql/security/03_sqli_and_access_tests.sql
   Purpose:      Tests: an SQL injection attempt fails; a user without privileges is blocked. Run the marked sections as the user named in each CONNECT line.
   ============================================================================= */


SET SERVEROUTPUT ON
SET ECHO ON
-- Replace localhost:1521 if your listener differs.

-- ===== A. SQL INJECTION (as bft_employee) =====
CONNECT bft_employee/"Employee#2026"@localhost:1521/b_20251sen260_aline_bft_db
SELECT SYS_CONTEXT('USERENV','CON_NAME') AS pdb, SYS_CONTEXT('USERENV','SESSION_USER') AS db_user FROM dual;

DECLARE
    c SYS_REFCURSOR; v_id NUMBER; v_name VARCHAR2(200); n NUMBER;
    PROCEDURE run(p_label VARCHAR2, p_text VARCHAR2) IS
    BEGIN
        c := aline_admin.pkg_bft_reports.search_stops(p_text); n := 0;
        LOOP FETCH c INTO v_id, v_name; EXIT WHEN c%NOTFOUND; n := n + 1; END LOOP; CLOSE c;
        DBMS_OUTPUT.PUT_LINE(RPAD(p_label, 38) || ' -> rows: ' || n);
    END;
BEGIN
    run('normal search "market"', 'market');                                  -- some rows
    run('injection  x'' OR ''1''=''1', 'x'' OR ''1''=''1');                    -- 0 rows: the text is searched literally
    run('injection  ''; DROP TABLE agency; --', '''; DROP TABLE agency; --');  -- 0 rows, nothing dropped
    BEGIN
        c := aline_admin.pkg_bft_reports.list_routes(1, 'route_id; DROP TABLE agency');
    EXCEPTION WHEN OTHERS THEN DBMS_OUTPUT.PUT_LINE('injection in ORDER BY -> ' || SQLERRM); END;     -- ORA-20200
    BEGIN
        c := aline_admin.pkg_bft_reports.list_routes(1, '1 UNION SELECT plate_number,1,1 FROM vehicles');
    EXCEPTION WHEN OTHERS THEN DBMS_OUTPUT.PUT_LINE('UNION injection in ORDER BY -> ' || SQLERRM); END;
END;
/
SELECT COUNT(*) AS agency_rows_still_there FROM aline_admin.agency;     -- 3

-- What NOT to do (never deploy): building the statement by joining text, e.g.
--   EXECUTE IMMEDIATE 'SELECT ... WHERE stop_name = ''' || p_name || '''';
-- with p_name = x' OR '1'='1 the WHERE clause becomes always true. Bind variables remove this problem.

-- ===== B. USER WITHOUT PRIVILEGES (as bft_auditor) =====
CONNECT bft_auditor/"Auditor#2026"@localhost:1521/b_20251sen260_aline_bft_db
SELECT SYS_CONTEXT('USERENV','CON_NAME') AS pdb, SYS_CONTEXT('USERENV','SESSION_USER') AS db_user FROM dual;
UPDATE aline_admin.vehicles SET status = 'IN_SERVICE' WHERE vehicle_id = 7;      -- ORA-01031 insufficient privileges
INSERT INTO aline_admin.fare_transactions (run_id, fare_id, card_hash, validation_time, amount_rwf) VALUES (1, 0, 'X', SYSTIMESTAMP, 220);   -- ORA-00942 (no access at all)
SELECT COUNT(*) AS auditor_can_read_audit_log FROM aline_admin.audit_log;        -- works: auditors read the log

-- ===== C. EMPLOYEE cannot read the audit log =====
CONNECT bft_employee/"Employee#2026"@localhost:1521/b_20251sen260_aline_bft_db
SELECT COUNT(*) FROM aline_admin.audit_log;                                      -- ORA-00942
