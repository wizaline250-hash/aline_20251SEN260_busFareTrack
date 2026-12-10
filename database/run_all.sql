SET SERVEROUTPUT ON;
SET LINESIZE 150;
SET PAGESIZE 100;

SPOOL busfaretrack_phase_execution.log

@@ddl/01_create_tables.sql
@@ddl/02_constraints.sql
@@dml/01_load_sample_data.sql
@@plsql/01_bus_revenue_pkg.sql
@@tests/test_bus_revenue_pkg.sql

SPOOL OFF;
