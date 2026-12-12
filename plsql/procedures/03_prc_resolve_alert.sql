/* =============================================================================
   Name:         Uwimana Aline
   Student ID:   20251SEN260
   Group:        B
   Project:      busFareTrack (Public Bus Trip and Fare/Revenue Monitor)
   PDB / Schema: b_20251sen260_aline_bft_db / ALINE_ADMIN
   Script:       plsql/procedures/03_prc_resolve_alert.sql
   Purpose:      Procedure PRC_RESOLVE_ALERT: manager closes a revenue alert with a note. Rejects unknown alerts and alerts already resolved. No COMMIT.
   ============================================================================= */


CREATE OR REPLACE PROCEDURE prc_resolve_alert (
    p_alert_id IN revenue_alerts.alert_id%TYPE,
    p_note     IN revenue_alerts.notes%TYPE
) IS
    v_status revenue_alerts.alert_status%TYPE;
BEGIN
    SELECT alert_status INTO v_status FROM revenue_alerts WHERE alert_id = p_alert_id FOR UPDATE;

    IF v_status = 'RESOLVED' THEN
        pkg_bft_audit.log_event('REVENUE_ALERTS', 'RESOLVE_ALERT', TO_CHAR(p_alert_id), pkg_bft_audit.c_denied, 'Already resolved');
        RAISE_APPLICATION_ERROR(-20008, 'Alert ' || p_alert_id || ' is already resolved.');
    END IF;

    UPDATE revenue_alerts SET alert_status = 'RESOLVED', notes = SUBSTR(p_note, 1, 255) WHERE alert_id = p_alert_id;
    pkg_bft_audit.log_event('REVENUE_ALERTS', 'RESOLVE_ALERT', TO_CHAR(p_alert_id), pkg_bft_audit.c_allowed, 'Resolved');
EXCEPTION
    WHEN NO_DATA_FOUND THEN
        pkg_bft_audit.log_event('REVENUE_ALERTS', 'RESOLVE_ALERT', TO_CHAR(p_alert_id), pkg_bft_audit.c_denied, 'Unknown alert');
        RAISE_APPLICATION_ERROR(-20007, 'Unknown alert id: ' || p_alert_id);
    WHEN OTHERS THEN
        IF SQLCODE BETWEEN -20999 AND -20000 THEN RAISE; END IF;
        RAISE_APPLICATION_ERROR(-20099, 'prc_resolve_alert failed: ' || SQLERRM);
END prc_resolve_alert;
/
SHOW ERRORS
