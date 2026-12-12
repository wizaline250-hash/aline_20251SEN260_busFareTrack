/* =============================================================================
   Name:         Uwimana Aline
   Student ID:   20251SEN260
   Group:        B
   Project:      busFareTrack (Public Bus Trip and Fare/Revenue Monitor)
   PDB / Schema: b_20251sen260_aline_bft_db / ALINE_ADMIN
   Script:       plsql/triggers/04_prc_enforce_change_rule.sql
   Purpose:      Shared rule engine used by every trigger: decides, writes the audit row (ALLOWED or DENIED) in an autonomous transaction, and raises a clear error when denied.
   ============================================================================= */


CREATE OR REPLACE PROCEDURE prc_enforce_change_rule (
    p_table     IN VARCHAR2,
    p_operation IN VARCHAR2,                 -- INSERT / UPDATE / DELETE
    p_target    IN VARCHAR2 DEFAULT NULL
) IS
    v_user    VARCHAR2(60) := SYS_CONTEXT('USERENV', 'SESSION_USER');
    v_reason  VARCHAR2(10);
    v_today   DATE := pkg_bft_calendar.get_today;
    v_dayname VARCHAR2(40) := TO_CHAR(v_today, 'FMDay DD-Mon-YYYY', 'NLS_DATE_LANGUAGE=ENGLISH');
    v_hname   holidays.holiday_name%TYPE;
    v_msg     VARCHAR2(250);
BEGIN
    -- the schema owner maintains the system (loads, deployments) and is not an "employee"; it is still logged
    IF v_user IN ('ALINE_ADMIN', 'SYS', 'SYSTEM') THEN
        pkg_bft_audit.log_event(p_table, p_operation, p_target, pkg_bft_audit.c_allowed, 'Schema owner (exempt from the weekday/holiday rule)');
        RETURN;
    END IF;

    v_reason := fn_is_restricted_day(v_today);
    IF v_reason = 'NONE' THEN
        pkg_bft_audit.log_event(p_table, p_operation, p_target, pkg_bft_audit.c_allowed, 'Weekend, not a holiday: ' || v_dayname);
        RETURN;
    END IF;

    IF v_reason = 'HOLIDAY' THEN
        SELECT holiday_name INTO v_hname FROM holidays WHERE holiday_date = v_today;
        v_msg := 'DENIED: ' || p_operation || ' on ' || p_table || ' is not allowed on a public holiday (' || v_hname || ', ' || v_dayname || ').';
        pkg_bft_audit.log_event(p_table, p_operation, p_target, pkg_bft_audit.c_denied, v_msg);
        RAISE_APPLICATION_ERROR(-20101, v_msg);
    ELSE
        v_msg := 'DENIED: ' || p_operation || ' on ' || p_table || ' is not allowed on weekdays (Monday-Friday). Today is ' || v_dayname || '. Try again on a weekend.';
        pkg_bft_audit.log_event(p_table, p_operation, p_target, pkg_bft_audit.c_denied, v_msg);
        RAISE_APPLICATION_ERROR(-20100, v_msg);
    END IF;
END prc_enforce_change_rule;
/
SHOW ERRORS
