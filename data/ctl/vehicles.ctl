-- vehicles.ctl  (Student 20251SEN260 - busFareTrack). Run from the data/ctl folder.
-- Record terminator is CR+LF; line breaks INSIDE quoted fields (routes.route_desc) are bare LF, so they stay in the field.
OPTIONS (SKIP=1, ERRORS=0)
LOAD DATA
CHARACTERSET UTF8
INFILE '../synthetic/vehicles.csv' "str '\r\n'"
TRUNCATE
INTO TABLE stg_vehicles
FIELDS TERMINATED BY ',' OPTIONALLY ENCLOSED BY '"'
TRAILING NULLCOLS
(
  load_row RECNUM,
  vehicle_id CHAR(500),
  agency_id CHAR(500),
  plate_number CHAR(500),
  capacity CHAR(500),
  status CHAR(500)
)
