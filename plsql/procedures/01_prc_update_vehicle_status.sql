/* =============================================================================
   Name:         Uwimana Aline
   Student ID:   20251SEN260
   Group:        B
   Project:      busFareTrack (Public Bus Trip and Fare/Revenue Monitor)
   PDB / Schema: b_20251sen260_aline_bft_db / ALINE_ADMIN
   Script:       plsql/procedures/01_prc_update_vehicle_status.sql
   Purpose:      Procedure PRC_UPDATE_VEHICLE_STATUS: changes a bus status. p_status is IN OUT: the caller sends any spelling and gets the normalised value back. No COMMIT (caller decides).
   ============================================================================= */


CREATE OR REPLACE PROCEDURE prc_update_vehicle_status (
    p_vehicle_id IN     vehicles.vehicle_id%TYPE,
    p_status     IN OUT vehicles.status%TYPE
) IS
BEGIN
    p_status := UPPER(REPLACE(TRIM(p_status), ' ', '_'));        -- 'out of service ' -> 'OUT_OF_SERVICE'

    IF p_status NOT IN ('IN_SERVICE', 'MAINTENANCE', 'OUT_OF_SERVICE') THEN
        pkg_bft_audit.log_event('VEHICLES', 'UPDATE_STATUS', TO_CHAR(p_vehicle_id), pkg_bft_audit.c_denied, 'Invalid status ' || p_status);
        RAISE_APPLICATION_ERROR(-20006, 'Invalid status "' || p_status || '". Use IN_SERVICE, MAINTENANCE or OUT_OF_SERVICE.');
    END IF;

    UPDATE vehicles SET status = p_status WHERE vehicle_id = p_vehicle_id;
    IF SQL%ROWCOUNT = 0 THEN
        pkg_bft_audit.log_event('VEHICLES', 'UPDATE_STATUS', TO_CHAR(p_vehicle_id), pkg_bft_audit.c_denied, 'Unknown vehicle');
        RAISE_APPLICATION_ERROR(-20005, 'Unknown vehicle id: ' || p_vehicle_id);
    END IF;

    pkg_bft_audit.log_event('VEHICLES', 'UPDATE_STATUS', TO_CHAR(p_vehicle_id), pkg_bft_audit.c_allowed, 'Status set to ' || p_status);
EXCEPTION
    WHEN OTHERS THEN
        IF SQLCODE BETWEEN -20999 AND -20000 THEN RAISE; END IF;
        RAISE_APPLICATION_ERROR(-20099, 'prc_update_vehicle_status failed: ' || SQLERRM);
END prc_update_vehicle_status;
/
SHOW ERRORS
