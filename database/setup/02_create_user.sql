/*
  Name:         UWINAMA Aline
  Student ID:   20251SEN260
  Group:        B
  Project Name: busFareTrack
  Script:       02_create_user.sql
*/

ALTER SESSION SET CONTAINER = b_20251sen260_aline_bft_db;

CREATE USER aline_admin IDENTIFIED BY "Aline"
  QUOTA UNLIMITED ON USERS;

GRANT CONNECT, RESOURCE, DBA TO aline_admin;