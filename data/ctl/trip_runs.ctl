-- trip_runs.ctl  (Student 20251SEN260 - busFareTrack). Run from the data/ctl folder.
-- Record terminator is CR+LF; line breaks INSIDE quoted fields (routes.route_desc) are bare LF, so they stay in the field.
OPTIONS (SKIP=1, ERRORS=0)
LOAD DATA
CHARACTERSET UTF8
INFILE '../synthetic/trip_runs.csv' "str '\r\n'"
TRUNCATE
INTO TABLE stg_trip_runs
FIELDS TERMINATED BY ',' OPTIONALLY ENCLOSED BY '"'
TRAILING NULLCOLS
(
  load_row RECNUM,
  run_id CHAR(500),
  trip_id CHAR(500),
  vehicle_id CHAR(500),
  run_date CHAR(500),
  run_status CHAR(500),
  expected_revenue_rwf CHAR(500)
)
