/*
  Name:         Uwimana Aline
  Student ID:   20251SEN260
  Group:        B
  Project Name: busFareTrack (Public Bus Trip and Fare/Revenue Monitor)
  Script:       03_tablespaces.sql
*/

ALTER SESSION SET CONTAINER = b_20251sen260_aline_bft_db;

CREATE TABLESPACE bft_data
  DATAFILE '<datafile_path>/b_20251sen260_aline_bft_db/bft_data01.dbf' SIZE 100M
  AUTOEXTEND ON NEXT 10M MAXSIZE 1G;

CREATE TABLESPACE bft_idx
  DATAFILE '<datafile_path>/b_20251sen260_aline_bft_db/bft_idx01.dbf' SIZE 50M
  AUTOEXTEND ON NEXT 10M MAXSIZE 500M;

CREATE TEMPORARY TABLESPACE bft_temp
  TEMPFILE '<datafile_path>/b_20251sen260_aline_bft_db/bft_temp01.dbf' SIZE 50M
  AUTOEXTEND ON NEXT 10M MAXSIZE 500M;

ALTER USER aline_admin
  DEFAULT TABLESPACE bft_data
  TEMPORARY TABLESPACE bft_temp
  QUOTA UNLIMITED ON bft_data
  QUOTA UNLIMITED ON bft_idx;