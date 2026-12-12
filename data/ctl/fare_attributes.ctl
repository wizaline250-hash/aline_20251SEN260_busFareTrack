-- fare_attributes.ctl  (Student 20251SEN260 - busFareTrack). Run from the data/ctl folder.
-- Record terminator is CR+LF; line breaks INSIDE quoted fields (routes.route_desc) are bare LF, so they stay in the field.
OPTIONS (SKIP=1, ERRORS=0)
LOAD DATA
CHARACTERSET UTF8
INFILE '../raw/Kigali_GTFS/fare_attributes.txt' "str '\r\n'"
TRUNCATE
INTO TABLE stg_fare_attributes
FIELDS TERMINATED BY ',' OPTIONALLY ENCLOSED BY '"'
TRAILING NULLCOLS
(
  load_row RECNUM,
  fare_id CHAR(500),
  price CHAR(500),
  currency_type CHAR(500),
  payment_method CHAR(500),
  transfers CHAR(500),
  agency_id CHAR(500)
)
