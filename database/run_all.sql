/* =============================================================================
   Name:         Uwimana Aline
   Student ID:   20251SEN260
   Group:        B
   Project:      busFareTrack (Public Bus Trip and Fare/Revenue Monitor)
   PDB / Schema: b_20251sen260_aline_bft_db / ALINE_ADMIN
   Script:       database/run_all.sql
   Purpose:      Run the whole Phase III-VI build in order from SQL*Plus as ALINE_ADMIN connected to the PDB. Staging load (SQL*Loader) happens between 05 and 06.
   ============================================================================= */

SET ECHO ON
SET SERVEROUTPUT ON
SET LINESIZE 180
SPOOL busfaretrack_run_all.log

@@ddl/01_create_tables.sql
@@ddl/02_constraints.sql
@@ddl/03_indexes.sql
@@ddl/04_views.sql          -- (views need data only when queried; fine to run now)
@@dml/05_staging_load.sql
PROMPT >>> NOW run data\ctl\load_all.bat in a command prompt, then continue <<<
PAUSE Press ENTER after the SQL*Loader run has finished...
@@dml/06_clean.sql
@@dml/07_load_tables.sql
@@dml/08_seed_settings.sql
@@tests/10_validation.sql
@@tests/08_constraint_tests.sql
@@tests/09_cascade_tests.sql
@@../plsql/00_run_all.sql
@@../plsql/analytics/00_populate_daily_revenue.sql
@@../tests/00_setup_test_results.sql
@@../tests/01_test_functions.sql
@@../tests/02_test_procedures.sql
@@../tests/03_test_package.sql
@@../tests/04_test_transaction_rollback.sql
-- Phase VI (create the triggers LAST so the loads above are not blocked)
@@../plsql/triggers/01_seed_holidays.sql
@@../plsql/triggers/02_pkg_bft_calendar.sql
@@../plsql/triggers/03_fn_is_restricted_day.sql
@@../plsql/triggers/04_prc_enforce_change_rule.sql
@@../plsql/security/02_pkg_bft_reports.sql
@@../plsql/security/01_roles_users.sql
@@../plsql/triggers/05_triggers_simple.sql
@@../plsql/triggers/06_trigger_compound.sql
SPOOL OFF
