-- trips.ctl  (Student 20251SEN260 - busFareTrack). Run from the data/ctl folder.
-- Record terminator is CR+LF; line breaks INSIDE quoted fields (routes.route_desc) are bare LF, so they stay in the field.
OPTIONS (SKIP=1, ERRORS=0)
LOAD DATA
CHARACTERSET UTF8
INFILE '../raw/Kigali_GTFS/trips.txt' "str '\r\n'"
TRUNCATE
INTO TABLE stg_trips
FIELDS TERMINATED BY ',' OPTIONALLY ENCLOSED BY '"'
TRAILING NULLCOLS
(
  load_row RECNUM,
  route_id CHAR(500),
  service_id CHAR(500),
  trip_id CHAR(500),
  direction_id CHAR(500),
  shape_id CHAR(500)
)
