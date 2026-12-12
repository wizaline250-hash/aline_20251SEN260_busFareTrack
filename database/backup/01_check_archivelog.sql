/* =============================================================================
   Name:         Uwimana Aline
   Student ID:   20251SEN260
   Group:        B
   Project:      busFareTrack (Public Bus Trip and Fare/Revenue Monitor)
   PDB / Schema: b_20251sen260_aline_bft_db / ALINE_ADMIN
   Script:       database/backup/01_check_archivelog.sql
   Purpose:      Check archive log mode and PDB status
   ============================================================================= */

SET LINESIZE 150;
SET PAGESIZE 100;
COLUMN name FORMAT A32;
COLUMN open_mode FORMAT A14;
COLUMN log_mode FORMAT A16;
COLUMN flashback_on FORMAT A16;

SELECT name, open_mode, log_mode, flashback_on FROM v$database;
SELECT con_id, name, open_mode, restricted FROM v$pdbs ORDER BY con_id;
