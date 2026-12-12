/* =============================================================================
   Name:         Uwimana Aline
   Student ID:   20251SEN260
   Group:        B
   Project:      busFareTrack (Public Bus Trip and Fare/Revenue Monitor)
   PDB / Schema: b_20251sen260_aline_bft_db / ALINE_ADMIN
   Script:       database/backup/03_recovery_procedures.sql
   Purpose:      Reference recovery scenarios (table recovery, PDB PITR, flashback)
   ============================================================================= */

-- =============================================================================
-- Project: busFareTrack (Kigali Transit & Bus Fare Monitoring System)
-- PDB:     b_20251sen260_aline_bft_db
-- Schema:  ALINE_ADMIN
-- File:    database/backup/03_recovery_procedures.sql
-- Purpose: Reference scripts for RMAN table recovery, PDB point-in-time recovery,
--          and Flashback / Data Pump logical recovery options
-- =============================================================================

-- -----------------------------------------------------------------------------
-- SCENARIO A: RMAN RECOVER TABLE (Recover a single dropped/corrupted table
--             such as FARE_ATTRIBUTES into PDB b_20251sen260_aline_bft_db)
-- Run in RMAN connected as TARGET / :
-- -----------------------------------------------------------------------------
/*
RECOVER TABLE aline_admin.fare_attributes
    OF PLUGGABLE DATABASE b_20251sen260_aline_bft_db
    UNTIL TIME "TO_DATE('2026-12-10 16:00:00', 'YYYY-MM-DD HH24:MI:SS')"
    AUXILIARY DESTINATION 'C:\Users\HP C\3D Objects\aline_20251SEN260_busFareTrack\backups\rman\aux_rec';
*/

-- -----------------------------------------------------------------------------
-- SCENARIO B: RMAN PDB Point-In-Time Recovery (PITR)
-- Run in RMAN connected as TARGET / :
-- -----------------------------------------------------------------------------
/*
RUN {
    ALTER PLUGGABLE DATABASE b_20251sen260_aline_bft_db CLOSE IMMEDIATE;
    SET UNTIL TIME "TO_DATE('2026-12-10 16:00:00', 'YYYY-MM-DD HH24:MI:SS')";
    RESTORE PLUGGABLE DATABASE b_20251sen260_aline_bft_db;
    RECOVER PLUGGABLE DATABASE b_20251sen260_aline_bft_db;
    ALTER PLUGGABLE DATABASE b_20251sen260_aline_bft_db OPEN RESETLOGS;
}
*/

-- -----------------------------------------------------------------------------
-- SCENARIO C: Flashback Table (Fast undo of accidental DML inside PDB)
-- Run in SQL*Plus connected as ALINE_ADMIN to b_20251sen260_aline_bft_db:
-- (Requires ROW MOVEMENT enabled on the target table)
-- -----------------------------------------------------------------------------
ALTER TABLE fare_attributes ENABLE ROW MOVEMENT;
ALTER TABLE fare_rules ENABLE ROW MOVEMENT;
ALTER TABLE routes ENABLE ROW MOVEMENT;

-- Example flashback to a timestamp before accidental tariff changes:
-- FLASHBACK TABLE fare_attributes TO TIMESTAMP (SYSTIMESTAMP - INTERVAL '15' MINUTE);

-- Verify row movement status across busFareTrack tables
SELECT table_name,
       row_movement
FROM user_tables
ORDER BY table_name;
