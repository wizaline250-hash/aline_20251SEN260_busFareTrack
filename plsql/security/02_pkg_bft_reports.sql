/* =============================================================================
   Name:         Uwimana Aline
   Student ID:   20251SEN260
   Group:        B
   Project:      busFareTrack (Public Bus Trip and Fare/Revenue Monitor)
   PDB / Schema: b_20251sen260_aline_bft_db / ALINE_ADMIN
   Script:       plsql/security/02_pkg_bft_reports.sql
   Purpose:      Task 6 / SQL injection: the only dynamic SQL in the project. Values go in through bind variables; the sort column goes through a whitelist plus DBMS_ASSERT.
   ============================================================================= */


CREATE OR REPLACE PACKAGE pkg_bft_reports AS
    FUNCTION search_stops (p_name      IN VARCHAR2)                                   RETURN SYS_REFCURSOR;
    FUNCTION list_routes  (p_agency_id IN NUMBER, p_order_by IN VARCHAR2 DEFAULT 'ROUTE_SHORT_NAME') RETURN SYS_REFCURSOR;
END pkg_bft_reports;
/

CREATE OR REPLACE PACKAGE BODY pkg_bft_reports AS
    FUNCTION search_stops (p_name IN VARCHAR2) RETURN SYS_REFCURSOR IS
        v_cur SYS_REFCURSOR;
    BEGIN
        IF p_name IS NULL OR LENGTH(p_name) > 100 THEN
            RAISE_APPLICATION_ERROR(-20201, 'Search text must be 1 to 100 characters.');
        END IF;
        -- SAFE: the user text is a BIND VARIABLE (:1), so it is always data and never SQL
        OPEN v_cur FOR
            'SELECT stop_id, stop_name FROM stops WHERE UPPER(stop_name) LIKE :1 ORDER BY stop_name FETCH FIRST 50 ROWS ONLY'
            USING '%' || UPPER(p_name) || '%';
        RETURN v_cur;
    END search_stops;

    FUNCTION list_routes (p_agency_id IN NUMBER, p_order_by IN VARCHAR2 DEFAULT 'ROUTE_SHORT_NAME') RETURN SYS_REFCURSOR IS
        v_cur SYS_REFCURSOR;
        v_col VARCHAR2(30);
    BEGIN
        -- a column NAME cannot be a bind variable, so it is chosen from a fixed list; anything else is rejected
        v_col := CASE UPPER(TRIM(p_order_by))
                     WHEN 'ROUTE_SHORT_NAME' THEN 'route_short_name'
                     WHEN 'ROUTE_LONG_NAME'  THEN 'route_long_name'
                     WHEN 'ROUTE_ID'         THEN 'route_id'
                 END;
        IF v_col IS NULL THEN
            RAISE_APPLICATION_ERROR(-20200, 'Invalid sort column. Use ROUTE_SHORT_NAME, ROUTE_LONG_NAME or ROUTE_ID.');
        END IF;
        v_col := DBMS_ASSERT.SIMPLE_SQL_NAME(v_col);      -- second line of defence
        OPEN v_cur FOR
            'SELECT route_id, route_short_name, route_long_name FROM routes WHERE agency_id = :1 ORDER BY ' || v_col
            USING p_agency_id;
        RETURN v_cur;
    END list_routes;
END pkg_bft_reports;
/
SHOW ERRORS
