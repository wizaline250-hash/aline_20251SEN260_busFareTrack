-- =============================================================================
-- Project: busFareTrack (Kigali Transit & Bus Fare Monitoring System)
-- Target:  CDB$ROOT + PDB b_20251sen260_aline_bft_db
-- File:    database/backup/01_check_archivelog.sql
-- Purpose: Verify ARCHIVELOG mode, FRA status, and PDB open mode before RMAN
-- =============================================================================

SET LINESIZE 150
SET PAGESIZE 100
COLUMN name FORMAT A32
COLUMN open_mode FORMAT A14
COLUMN log_mode FORMAT A16
COLUMN flashback_on FORMAT A16

-- 1. Check database ARCHIVELOG mode and flashback state (run as SYSDBA in CDB)
SELECT name,
       open_mode,
       log_mode,
       flashback_on
FROM v$database;

-- 2. Check all PDBs and confirm b_20251sen260_aline_bft_db is READ WRITE
SELECT con_id,
       name,
       open_mode,
       restricted
FROM v$pdbs
ORDER BY con_id;

-- 3. Check Fast Recovery Area (FRA) usage if configured
SELECT name,
       ROUND(space_limit / 1024 / 1024, 2) AS limit_mb,
       ROUND(space_used / 1024 / 1024, 2)  AS used_mb,
       ROUND(space_reclaimable / 1024 / 1024, 2) AS reclaimable_mb,
       number_of_files
FROM v$recovery_file_dest;

-- 4. If LOG_MODE is NOARCHIVELOG, enable ARCHIVELOG in CDB mount mode:
--    SHUTDOWN IMMEDIATE;
--    STARTUP MOUNT;
--    ALTER DATABASE ARCHIVELOG;
--    ALTER DATABASE OPEN;
--    ALTER PLUGGABLE DATABASE b_20251sen260_aline_bft_db OPEN;
