-- fare_transactions.ctl  (Student 20251SEN260 - busFareTrack). Run from the data/ctl folder.
-- Record terminator is CR+LF; line breaks INSIDE quoted fields (routes.route_desc) are bare LF, so they stay in the field.
OPTIONS (SKIP=1, ERRORS=0)
LOAD DATA
CHARACTERSET UTF8
INFILE '../synthetic/fare_transactions.csv' "str '\r\n'"
TRUNCATE
INTO TABLE stg_fare_transactions
FIELDS TERMINATED BY ',' OPTIONALLY ENCLOSED BY '"'
TRAILING NULLCOLS
(
  load_row RECNUM,
  txn_id CHAR(500),
  run_id CHAR(500),
  fare_id CHAR(500),
  card_hash CHAR(500),
  validation_time CHAR(500),
  amount_rwf CHAR(500),
  payment_channel CHAR(500),
  txn_status CHAR(500)
)
