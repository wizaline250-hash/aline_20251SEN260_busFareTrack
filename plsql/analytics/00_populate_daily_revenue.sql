/* =============================================================================
   Name:         Uwimana Aline
   Student ID:   20251SEN260
   Group:        B
   Project:      busFareTrack (Public Bus Trip and Fare/Revenue Monitor)
   PDB / Schema: b_20251sen260_aline_bft_db / ALINE_ADMIN
   Script:       plsql/analytics/00_populate_daily_revenue.sql
   Purpose:      Closes every loaded business day (2026-11-16 to 2026-12-09) so DAILY_REVENUE and REVENUE_ALERTS contain data. The COMMIT is here, in the calling program, on purpose.
   ============================================================================= */


SET SERVEROUTPUT ON
DECLARE
    v_alerts NUMBER;
    v_total  NUMBER := 0;
BEGIN
    FOR d IN (SELECT DISTINCT run_date FROM trip_runs ORDER BY run_date) LOOP
        pkg_bft_revenue.close_day(d.run_date, v_alerts);
        v_total := v_total + v_alerts;
    END LOOP;
    COMMIT;                                   -- one unit of work: all days or none
    DBMS_OUTPUT.PUT_LINE('Days closed; alerts raised in total: ' || v_total);
END;
/
SELECT COUNT(*) AS daily_revenue_rows FROM daily_revenue;
SELECT severity, COUNT(*) AS alerts FROM revenue_alerts GROUP BY severity ORDER BY severity;
