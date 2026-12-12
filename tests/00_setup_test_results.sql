/* =============================================================================
   Name:         Uwimana Aline
   Student ID:   20251SEN260
   Group:        B
   Project:      busFareTrack (Public Bus Trip and Fare/Revenue Monitor)
   PDB / Schema: b_20251sen260_aline_bft_db / ALINE_ADMIN
   Script:       tests/00_setup_test_results.sql
   Purpose:      Test infrastructure: TEST_RESULTS table + PRC_TEST_LOG so every test records expected vs actual (Testing question 4).
   ============================================================================= */


CREATE TABLE test_results (
    test_id      VARCHAR2(10)  CONSTRAINT nn_test_results_test_id NOT NULL,
    description  VARCHAR2(200) CONSTRAINT nn_test_results_description NOT NULL,
    expected     VARCHAR2(200),
    actual       VARCHAR2(200),
    status       VARCHAR2(4)   CONSTRAINT nn_test_results_status NOT NULL,
    tested_at    TIMESTAMP DEFAULT SYSTIMESTAMP CONSTRAINT nn_test_results_tested_at NOT NULL,
    CONSTRAINT pk_test_results PRIMARY KEY (test_id) USING INDEX TABLESPACE bft_idx,
    CONSTRAINT ck_test_results_status CHECK (status IN ('PASS','FAIL'))
) TABLESPACE bft_data;

CREATE OR REPLACE PROCEDURE prc_test_log (
    p_id IN VARCHAR2, p_desc IN VARCHAR2, p_expected IN VARCHAR2, p_actual IN VARCHAR2
) IS
    PRAGMA AUTONOMOUS_TRANSACTION;      -- results survive the ROLLBACK that cleans the test data
BEGIN
    DELETE FROM test_results WHERE test_id = p_id;
    INSERT INTO test_results (test_id, description, expected, actual, status)
    VALUES (p_id, SUBSTR(p_desc, 1, 200), p_expected, p_actual,
            CASE WHEN p_expected = p_actual OR (p_expected IS NULL AND p_actual IS NULL) THEN 'PASS' ELSE 'FAIL' END);
    COMMIT;
END prc_test_log;
/
SHOW ERRORS

-- helper: PL/SQL cannot pass a sub-query as a procedure argument, so tests read values through this function
CREATE OR REPLACE FUNCTION fn_test_q (p_sql IN VARCHAR2) RETURN VARCHAR2 IS
    v VARCHAR2(200);
BEGIN
    EXECUTE IMMEDIATE p_sql INTO v;
    RETURN v;
EXCEPTION
    WHEN NO_DATA_FOUND THEN RETURN NULL;
END fn_test_q;
/
SHOW ERRORS
