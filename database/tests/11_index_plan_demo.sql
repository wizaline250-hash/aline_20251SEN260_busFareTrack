/* =============================================================================
   Name:         Uwimana Aline
   Student ID:   20251SEN260
   Group:        B
   Project:      busFareTrack (Public Bus Trip and Fare/Revenue Monitor)
   PDB / Schema: b_20251sen260_aline_bft_db / ALINE_ADMIN
   Script:       database/tests/11_index_plan_demo.sql
   Purpose:      Task 5: execution plan of one query BEFORE and AFTER the function-based index idx_stops_name_upper.
   ============================================================================= */

SET ECHO ON
SET LINESIZE 160
SET PAGESIZE 100
-- BEFORE: remove the index (03_indexes.sql creates it)
DROP INDEX idx_stops_name_upper;
EXPLAIN PLAN SET STATEMENT_ID = 'before' FOR
SELECT stop_id, stop_name FROM stops WHERE UPPER(stop_name) = 'CITY MARKET';
SELECT * FROM TABLE(DBMS_XPLAN.DISPLAY(NULL, 'before', 'BASIC +COST'));     -- expect TABLE ACCESS FULL on STOPS

-- AFTER: create it again
CREATE INDEX idx_stops_name_upper ON stops (UPPER(stop_name)) TABLESPACE bft_idx;
BEGIN DBMS_STATS.GATHER_TABLE_STATS(USER, 'STOPS', cascade => TRUE); END;
/
EXPLAIN PLAN SET STATEMENT_ID = 'after' FOR
SELECT stop_id, stop_name FROM stops WHERE UPPER(stop_name) = 'CITY MARKET';
SELECT * FROM TABLE(DBMS_XPLAN.DISPLAY(NULL, 'after', 'BASIC +COST'));      -- expect INDEX RANGE SCAN IDX_STOPS_NAME_UPPER
-- Write down the two COST values and the operation names in the screenshot caption.
