/* =============================================================================
   Name:         Uwimana Aline
   Student ID:   20251SEN260
   Group:        B
   Project:      busFareTrack (Public Bus Trip and Fare/Revenue Monitor)
   PDB / Schema: b_20251sen260_aline_bft_db / ALINE_ADMIN
   Script:       plsql/triggers/06_trigger_compound.sql
   Purpose:      Task 3: the compound trigger on FARE_TRANSACTIONS - rule check once per statement (BEFORE STATEMENT), row collection (AFTER EACH ROW), one summary audit row (AFTER STATEMENT).
   ============================================================================= */


CREATE OR REPLACE TRIGGER trg_fare_txn_compound
FOR INSERT OR UPDATE OR DELETE ON fare_transactions
COMPOUND TRIGGER
    TYPE t_ids IS TABLE OF fare_transactions.txn_id%TYPE INDEX BY PLS_INTEGER;
    g_ids   t_ids;                    -- first few txn ids touched by this statement
    g_rows  PLS_INTEGER;              -- rows touched by this statement
    g_op    VARCHAR2(10);

    BEFORE STATEMENT IS
    BEGIN
        g_op   := CASE WHEN INSERTING THEN 'INSERT' WHEN UPDATING THEN 'UPDATE' ELSE 'DELETE' END;
        g_rows := 0;
        g_ids.DELETE;
        prc_enforce_change_rule('FARE_TRANSACTIONS', g_op);      -- logs ALLOWED/DENIED; raises -20100/-20101 when denied
    END BEFORE STATEMENT;

    AFTER EACH ROW IS
    BEGIN
        g_rows := g_rows + 1;
        IF g_ids.COUNT < 5 THEN
            g_ids(g_ids.COUNT + 1) := NVL(:NEW.txn_id, :OLD.txn_id);
        END IF;
    END AFTER EACH ROW;

    AFTER STATEMENT IS
        v_list VARCHAR2(100);
    BEGIN
        FOR i IN 1 .. g_ids.COUNT LOOP
            v_list := v_list || CASE WHEN i > 1 THEN ',' END || g_ids(i);
        END LOOP;
        -- the table is no longer mutating here, so the statement summary is safe to write
        pkg_bft_audit.log_event('FARE_TRANSACTIONS', g_op || '_SUMMARY', v_list, pkg_bft_audit.c_allowed,
                                g_rows || ' row(s) changed' || CASE WHEN g_rows > 5 THEN ' (first 5 ids shown)' END);
    END AFTER STATEMENT;
END trg_fare_txn_compound;
/
SHOW ERRORS

SELECT trigger_name, trigger_type, triggering_event, table_name, status FROM user_triggers ORDER BY table_name, trigger_name;
