/*
  Name:         Uwimana Aline
  Student ID:   20251SEN260
  Group:        B
  Project Name: busFareTrack (Public Bus Trip and Fare/Revenue Monitor)
  Script:       04_archive_log.sql

  Why ARCHIVELOG cannot be enabled for a single PDB:
  In an Oracle multitenant database, redo logs and archive log mode apply to the
  entire Container Database (CDB) rather than an individual PDB. Every PDB shares
  the CDB's redo log stream and background archiver processes. Switching modes
  requires SYSDBA privileges in the CDB root and a coordinated restart of the CDB.
*/

ALTER SESSION SET CONTAINER = CDB$ROOT;

-- Check current archive log mode
ARCHIVE LOG LIST;
SELECT log_mode FROM v$database;

-- Steps to enable ARCHIVELOG mode on a dedicated/local CDB
-- (Do NOT run on a shared lab server):
-- SHUTDOWN IMMEDIATE;
-- STARTUP MOUNT;
-- ALTER DATABASE ARCHIVELOG;
-- ALTER DATABASE OPEN;
-- ARCHIVE LOG LIST;