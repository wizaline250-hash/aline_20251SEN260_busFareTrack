/* =============================================================================
   Name:         Uwimana Aline
   Student ID:   20251SEN260
   Group:        B
   Project:      busFareTrack (Public Bus Trip and Fare/Revenue Monitor)
   PDB / Schema: b_20251sen260_aline_bft_db / ALINE_ADMIN
   Script:       plsql/packages/01_pkg_bft_audit.sql
   Purpose:      Package PKG_BFT_AUDIT: the ONE place that writes AUDIT_LOG. log_event is an autonomous transaction so a DENIED attempt is saved even when the caller rolls back.
   ============================================================================= */


CREATE OR REPLACE PACKAGE pkg_bft_audit AS
    -- result values used everywhere (no magic strings elsewhere)
    c_allowed CONSTANT audit_log.result%TYPE := 'ALLOWED';
    c_denied  CONSTANT audit_log.result%TYPE := 'DENIED';

    PROCEDURE log_event (
        p_object_name IN audit_log.object_name%TYPE,
        p_action_type IN audit_log.action_type%TYPE,
        p_target_key  IN audit_log.target_key%TYPE,
        p_result      IN audit_log.result%TYPE,
        p_detail      IN audit_log.detail_message%TYPE DEFAULT NULL
    );
END pkg_bft_audit;
/

CREATE OR REPLACE PACKAGE BODY pkg_bft_audit AS
    PROCEDURE log_event (
        p_object_name IN audit_log.object_name%TYPE,
        p_action_type IN audit_log.action_type%TYPE,
        p_target_key  IN audit_log.target_key%TYPE,
        p_result      IN audit_log.result%TYPE,
        p_detail      IN audit_log.detail_message%TYPE DEFAULT NULL
    ) IS
        PRAGMA AUTONOMOUS_TRANSACTION;          -- own transaction: its COMMIT never touches the caller's data
    BEGIN
        INSERT INTO audit_log (db_user, object_name, action_type, target_key, result, detail_message)
        VALUES (SYS_CONTEXT('USERENV', 'SESSION_USER'), p_object_name, p_action_type, p_target_key, p_result,
                SUBSTR(p_detail, 1, 255));
        COMMIT;
    EXCEPTION
        WHEN OTHERS THEN
            ROLLBACK;                           -- auditing must never break the business operation
    END log_event;
END pkg_bft_audit;
/
SHOW ERRORS
