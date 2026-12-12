-- calendar.ctl  (Student 20251SEN260 - busFareTrack). Run from the data/ctl folder.
-- Record terminator is CR+LF; line breaks INSIDE quoted fields (routes.route_desc) are bare LF, so they stay in the field.
OPTIONS (SKIP=1, ERRORS=0)
LOAD DATA
CHARACTERSET UTF8
INFILE '../raw/Kigali_GTFS/calendar.txt' "str '\r\n'"
TRUNCATE
INTO TABLE stg_calendar
FIELDS TERMINATED BY ',' OPTIONALLY ENCLOSED BY '"'
TRAILING NULLCOLS
(
  load_row RECNUM,
  service_id CHAR(500),
  monday CHAR(500),
  tuesday CHAR(500),
  wednesday CHAR(500),
  thursday CHAR(500),
  friday CHAR(500),
  saturday CHAR(500),
  sunday CHAR(500),
  start_date CHAR(500),
  end_date CHAR(500)
)
