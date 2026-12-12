@echo off
REM Student 20251SEN260 - loads every raw file into its staging table (Task 7).
REM Run 05_staging_load.sql first (creates the stg_ tables). Run this file from the data\ctl folder.
sqlldr userid=aline_admin/Aline@localhost:1521/b_20251sen260_aline_bft_db control=agency.ctl log=agency.log bad=agency.bad
sqlldr userid=aline_admin/Aline@localhost:1521/b_20251sen260_aline_bft_db control=calendar.ctl log=calendar.log bad=calendar.bad
sqlldr userid=aline_admin/Aline@localhost:1521/b_20251sen260_aline_bft_db control=routes.ctl log=routes.log bad=routes.bad
sqlldr userid=aline_admin/Aline@localhost:1521/b_20251sen260_aline_bft_db control=stops.ctl log=stops.log bad=stops.bad
sqlldr userid=aline_admin/Aline@localhost:1521/b_20251sen260_aline_bft_db control=fare_attributes.ctl log=fare_attributes.log bad=fare_attributes.bad
sqlldr userid=aline_admin/Aline@localhost:1521/b_20251sen260_aline_bft_db control=fare_rules.ctl log=fare_rules.log bad=fare_rules.bad
sqlldr userid=aline_admin/Aline@localhost:1521/b_20251sen260_aline_bft_db control=trips.ctl log=trips.log bad=trips.bad
sqlldr userid=aline_admin/Aline@localhost:1521/b_20251sen260_aline_bft_db control=stop_times.ctl log=stop_times.log bad=stop_times.bad
sqlldr userid=aline_admin/Aline@localhost:1521/b_20251sen260_aline_bft_db control=frequencies.ctl log=frequencies.log bad=frequencies.bad
sqlldr userid=aline_admin/Aline@localhost:1521/b_20251sen260_aline_bft_db control=vehicles.ctl log=vehicles.log bad=vehicles.bad
sqlldr userid=aline_admin/Aline@localhost:1521/b_20251sen260_aline_bft_db control=trip_runs.ctl log=trip_runs.log bad=trip_runs.bad
sqlldr userid=aline_admin/Aline@localhost:1521/b_20251sen260_aline_bft_db control=fare_transactions.ctl log=fare_transactions.log bad=fare_transactions.bad
