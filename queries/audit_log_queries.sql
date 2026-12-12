/* =============================================================================
   Name:         Uwimana Aline
   Student ID:   20251SEN260
   Group:        B
   Project:      busFareTrack (Public Bus Trip and Fare/Revenue Monitor)
   PDB / Schema: b_20251sen260_aline_bft_db / ALINE_ADMIN
   Script:       queries/audit_log_queries.sql
   Purpose:      Phase VI: audit-log queries (run as ALINE_ADMIN or BFT_AUDITOR). Every attempt, allowed or denied, with the user name.
   ============================================================================= */


SET LINESIZE 200
SET PAGESIZE 60
COLUMN db_user FORMAT A14
COLUMN object_name FORMAT A18
COLUMN detail_message FORMAT A90

-- 1. Latest 20 attempts
SELECT audit_id, TO_CHAR(event_time, 'YYYY-MM-DD HH24:MI:SS') AS event_time, db_user, object_name, action_type, result, detail_message
FROM   audit_log ORDER BY audit_id DESC FETCH FIRST 20 ROWS ONLY;

-- 2. Denied attempts only
SELECT audit_id, TO_CHAR(event_time, 'YYYY-MM-DD HH24:MI:SS') AS event_time, db_user, object_name, action_type, detail_message
FROM   audit_log WHERE result = 'DENIED' ORDER BY audit_id DESC;

-- 3. Summary per user and result
SELECT db_user, result, COUNT(*) AS attempts FROM audit_log GROUP BY db_user, result ORDER BY db_user, result;

-- 4. Which tables are attacked most (denied attempts per table)
SELECT object_name, COUNT(*) AS denied_attempts FROM audit_log WHERE result = 'DENIED' GROUP BY object_name ORDER BY denied_attempts DESC;

-- 5. Attempts per hour (is something happening outside office hours?)
SELECT TRUNC(event_time, 'HH24') AS hour_slot, result, COUNT(*) AS attempts FROM audit_log GROUP BY TRUNC(event_time, 'HH24'), result ORDER BY hour_slot DESC FETCH FIRST 24 ROWS ONLY;

-- 6. Auditor's view
SELECT * FROM vw_audit_summary ORDER BY attempts DESC;
