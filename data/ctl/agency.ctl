-- agency.ctl  (Student 20251SEN260 - busFareTrack). Run from the data/ctl folder.
-- Record terminator is CR+LF; line breaks INSIDE quoted fields (routes.route_desc) are bare LF, so they stay in the field.
OPTIONS (SKIP=1, ERRORS=0)
LOAD DATA
CHARACTERSET UTF8
INFILE '../raw/Kigali_GTFS/agency.txt' "str '\r\n'"
TRUNCATE
INTO TABLE stg_agency
FIELDS TERMINATED BY ',' OPTIONALLY ENCLOSED BY '"'
TRAILING NULLCOLS
(
  load_row RECNUM,
  agency_id CHAR(500),
  agency_name CHAR(500),
  agency_url CHAR(500),
  agency_timezone CHAR(500)
)
