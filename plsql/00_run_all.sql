/* =============================================================================
   Name:         Uwimana Aline
   Student ID:   20251SEN260
   Group:        B
   Project:      busFareTrack (Public Bus Trip and Fare/Revenue Monitor)
   PDB / Schema: b_20251sen260_aline_bft_db / ALINE_ADMIN
   Script:       plsql/00_run_all.sql
   Purpose:      Compile every Phase V object in dependency order and prove there are no errors.
   ============================================================================= */


SET ECHO ON
SET SERVEROUTPUT ON
@@packages/01_pkg_bft_audit.sql
@@functions/01_fn_get_setting.sql
@@functions/02_fn_get_route_fare.sql
@@functions/03_fn_is_vehicle_in_service.sql
@@procedures/01_prc_update_vehicle_status.sql
@@procedures/02_prc_update_tariff.sql
@@procedures/03_prc_resolve_alert.sql
@@packages/02_pkg_bft_revenue.sql

-- Design question 7: proof that everything compiled (both queries must show VALID / no rows)
SELECT object_name, object_type, status FROM user_objects
WHERE  object_type IN ('PACKAGE','PACKAGE BODY','PROCEDURE','FUNCTION','TRIGGER') ORDER BY object_type, object_name;
SELECT name, type, line, text FROM user_errors ORDER BY name, sequence;
