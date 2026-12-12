-- stops.ctl  (Student 20251SEN260 - busFareTrack). Run from the data/ctl folder.
-- Record terminator is CR+LF; line breaks INSIDE quoted fields (routes.route_desc) are bare LF, so they stay in the field.
OPTIONS (SKIP=1, ERRORS=0)
LOAD DATA
CHARACTERSET UTF8
INFILE '../raw/Kigali_GTFS/stops.txt' "str '\r\n'"
TRUNCATE
INTO TABLE stg_stops
FIELDS TERMINATED BY ',' OPTIONALLY ENCLOSED BY '"'
TRAILING NULLCOLS
(
  load_row RECNUM,
  stop_id CHAR(500),
  stop_name CHAR(500),
  stop_lat CHAR(500),
  stop_lon CHAR(500)
)
