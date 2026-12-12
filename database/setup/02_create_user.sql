/*
  Name:         Uwimana Aline
  Student ID:   20251SEN260
  Group:        B
  Project Name: busFareTrack (Public Bus Trip and Fare/Revenue Monitor)
  Script:       02_create_user.sql
*/

/* The admin user was already created by CREATE PLUGGABLE DATABASE ... ADMIN USER in 01_create_pdb.sql,
   so this script must NOT run CREATE USER again (that would fail with ORA-01920). It completes the user instead. */
ALTER SESSION SET CONTAINER = b_20251sen260_aline_bft_db;

GRANT CREATE SESSION, DBA TO aline_admin;

-- Task 2: connect AS aline_admin and confirm (take the screenshot from THIS session, not from SYS):
--   sqlplus aline_admin/Aline@localhost:1521/b_20251sen260_aline_bft_db
SELECT SYS_CONTEXT('USERENV','CON_NAME') AS pdb, SYS_CONTEXT('USERENV','SESSION_USER') AS db_user, SYSTIMESTAMP AS checked_at FROM dual;
SELECT granted_role FROM dba_role_privs WHERE grantee = 'ALINE_ADMIN';
