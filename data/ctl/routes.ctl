-- routes.ctl  (Student 20251SEN260 - busFareTrack). Run from the data/ctl folder.
-- Record terminator is CR+LF; line breaks INSIDE quoted fields (routes.route_desc) are bare LF, so they stay in the field.
OPTIONS (SKIP=1, ERRORS=0)
LOAD DATA
CHARACTERSET UTF8
INFILE '../raw/Kigali_GTFS/routes.txt' "str '\r\n'"
TRUNCATE
INTO TABLE stg_routes
FIELDS TERMINATED BY ',' OPTIONALLY ENCLOSED BY '"'
TRAILING NULLCOLS
(
  load_row RECNUM,
  route_id CHAR(500),
  agency_id CHAR(500),
  route_short_name CHAR(500),
  route_long_name CHAR(500),
  route_type CHAR(500),
  route_desc CHAR(500)
)
