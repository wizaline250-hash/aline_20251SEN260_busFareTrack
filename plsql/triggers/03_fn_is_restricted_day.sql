/* =============================================================================
   Name:         Uwimana Aline
   Student ID:   20251SEN260
   Group:        B
   Project:      busFareTrack (Public Bus Trip and Fare/Revenue Monitor)
   PDB / Schema: b_20251sen260_aline_bft_db / ALINE_ADMIN
   Script:       plsql/triggers/03_fn_is_restricted_day.sql
   Purpose:      Task 2: FN_IS_RESTRICTED_DAY returns WEEKDAY, HOLIDAY or NONE for a date (default: today). Holiday wins over weekday.
   ============================================================================= */


CREATE OR REPLACE FUNCTION fn_is_restricted_day (
    p_date IN DATE DEFAULT NULL
) RETURN VARCHAR2 IS
    v_today        DATE := pkg_bft_calendar.get_today;
    v_day          DATE := TRUNC(NVL(p_date, pkg_bft_calendar.get_today));
    -- "upcoming month" window: from the 1st of this month to the last day of NEXT month.
    -- ADD_MONTHS/LAST_DAY handle month ends and the 31 Dec -> 1 Jan year change correctly.
    v_window_start DATE := TRUNC(v_today, 'MM');
    v_window_end   DATE := LAST_DAY(ADD_MONTHS(v_today, 1));
    v_cnt          NUMBER;
BEGIN
    SELECT COUNT(*) INTO v_cnt FROM holidays
     WHERE holiday_date = v_day AND holiday_date BETWEEN v_window_start AND v_window_end;
    IF v_cnt > 0 THEN
        RETURN 'HOLIDAY';
    END IF;

    -- NLS-independent weekday test: TRUNC(date,'IW') is the Monday of the ISO week, so 0..4 = Monday..Friday
    IF (v_day - TRUNC(v_day, 'IW')) < 5 THEN
        RETURN 'WEEKDAY';
    END IF;
    RETURN 'NONE';
EXCEPTION
    WHEN OTHERS THEN
        RAISE_APPLICATION_ERROR(-20102, 'fn_is_restricted_day failed: ' || SQLERRM);
END fn_is_restricted_day;
/
SHOW ERRORS
