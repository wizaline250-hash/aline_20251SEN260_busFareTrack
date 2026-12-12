/* =============================================================================
   Name:         Uwimana Aline
   Student ID:   20251SEN260
   Group:        B
   Project:      busFareTrack (Public Bus Trip and Fare/Revenue Monitor)
   PDB / Schema: b_20251sen260_aline_bft_db / ALINE_ADMIN
   Script:       plsql/functions/03_fn_is_vehicle_in_service.sql
   Purpose:      Function FN_IS_VEHICLE_IN_SERVICE: validation helper returning Y/N (usable in SQL, unlike BOOLEAN).
   ============================================================================= */


CREATE OR REPLACE FUNCTION fn_is_vehicle_in_service (
    p_vehicle_id IN vehicles.vehicle_id%TYPE
) RETURN CHAR IS
    v_status vehicles.status%TYPE;
BEGIN
    SELECT status INTO v_status FROM vehicles WHERE vehicle_id = p_vehicle_id;
    RETURN CASE WHEN v_status = 'IN_SERVICE' THEN 'Y' ELSE 'N' END;
EXCEPTION
    WHEN NO_DATA_FOUND THEN
        RAISE_APPLICATION_ERROR(-20005, 'Unknown vehicle id: ' || p_vehicle_id);
    WHEN OTHERS THEN
        IF SQLCODE BETWEEN -20999 AND -20000 THEN RAISE; END IF;
        RAISE_APPLICATION_ERROR(-20099, 'fn_is_vehicle_in_service failed: ' || SQLERRM);
END fn_is_vehicle_in_service;
/
SHOW ERRORS
