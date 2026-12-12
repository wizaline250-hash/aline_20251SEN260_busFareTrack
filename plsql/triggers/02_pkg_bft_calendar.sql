/* =============================================================================
   Name:         Uwimana Aline
   Student ID:   20251SEN260
   Group:        B
   Project:      busFareTrack (Public Bus Trip and Fare/Revenue Monitor)
   PDB / Schema: b_20251sen260_aline_bft_db / ALINE_ADMIN
   Script:       plsql/triggers/02_pkg_bft_calendar.sql
   Purpose:      Package PKG_BFT_CALENDAR: single source of "today". In test mode (SETTINGS.TEST_MODE = Y) a session can pretend it is another date, so weekend and holiday behaviour can be tested on a normal weekday.
   ============================================================================= */


CREATE OR REPLACE PACKAGE pkg_bft_calendar AS
    PROCEDURE set_test_date (p_date IN DATE);
    PROCEDURE clear_test_date;
    FUNCTION  get_today RETURN DATE;
END pkg_bft_calendar;
/

CREATE OR REPLACE PACKAGE BODY pkg_bft_calendar AS
    g_test_date DATE;                       -- private, per session; NULL = use the real date

    PROCEDURE set_test_date (p_date IN DATE) IS
    BEGIN
        IF fn_get_setting('TEST_MODE') <> 'Y' THEN
            RAISE_APPLICATION_ERROR(-20110, 'Test mode is off: the date cannot be overridden.');
        END IF;
        g_test_date := TRUNC(p_date);
    END set_test_date;

    PROCEDURE clear_test_date IS
    BEGIN
        g_test_date := NULL;
    END clear_test_date;

    FUNCTION get_today RETURN DATE IS
    BEGIN
        RETURN NVL(g_test_date, TRUNC(SYSDATE));
    END get_today;
END pkg_bft_calendar;
/
SHOW ERRORS
