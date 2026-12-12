-- frequencies.ctl  (Student 20251SEN260 - busFareTrack). Run from the data/ctl folder.
-- Record terminator is CR+LF; line breaks INSIDE quoted fields (routes.route_desc) are bare LF, so they stay in the field.
OPTIONS (SKIP=1, ERRORS=0)
LOAD DATA
CHARACTERSET UTF8
INFILE '../raw/Kigali_GTFS/frequencies.txt' "str '\r\n'"
TRUNCATE
INTO TABLE stg_frequencies
FIELDS TERMINATED BY ',' OPTIONALLY ENCLOSED BY '"'
TRAILING NULLCOLS
(
  load_row RECNUM,
  trip_id CHAR(500),
  start_time CHAR(500),
  end_time CHAR(500),
  headway_secs CHAR(500)
)
