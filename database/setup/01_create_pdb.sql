/*
  Name:         Uwimana Aline
  Student ID:   20251SEN260
  Group:        B
  Project Name: busFareTrack (Public Bus Trip and Fare/Revenue Monitor)
  Script:       01_create_pdb.sql
*/

ALTER SESSION SET CONTAINER = CDB$ROOT;

CREATE PLUGGABLE DATABASE b_20251sen260_aline_bft_db
  ADMIN USER aline_admin IDENTIFIED BY "Aline"
  ROLES = (DBA)
  FILE_NAME_CONVERT = ('<CDB_SEED_PATH>', '<datafile_path>/b_20251sen260_aline_bft_db/');

ALTER PLUGGABLE DATABASE b_20251sen260_aline_bft_db OPEN READ WRITE;
ALTER PLUGGABLE DATABASE b_20251sen260_aline_bft_db SAVE STATE;

SHOW PDBS;
SELECT name, open_mode FROM v$pdbs WHERE name = 'B_20251SEN260_ALINE_BFT_DB';