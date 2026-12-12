/* =============================================================================
   Name:         Uwimana Aline
   Student ID:   20251SEN260
   Group:        B
   Project:      busFareTrack (Public Bus Trip and Fare/Revenue Monitor)
   PDB / Schema: b_20251sen260_aline_bft_db / ALINE_ADMIN
   Script:       plsql/procedures/02_prc_update_tariff.sql
   Purpose:      Procedure PRC_UPDATE_TARIFF: changes the price of a fare tier after validating it against the MAX_FARE_RWF setting. No COMMIT.
   ============================================================================= */


CREATE OR REPLACE PROCEDURE prc_update_tariff (
    p_fare_id   IN fare_attributes.fare_id%TYPE,
    p_new_price IN fare_attributes.price%TYPE
) IS
    v_max   NUMBER := TO_NUMBER(fn_get_setting('MAX_FARE_RWF'));
    v_old   fare_attributes.price%TYPE;
BEGIN
    IF p_new_price IS NULL OR p_new_price <= 0 THEN
        pkg_bft_audit.log_event('FARE_ATTRIBUTES', 'UPDATE_TARIFF', TO_CHAR(p_fare_id), pkg_bft_audit.c_denied, 'Invalid price ' || p_new_price);
        RAISE_APPLICATION_ERROR(-20004, 'Price must be greater than 0 RWF.');
    END IF;
    IF p_new_price > v_max THEN
        pkg_bft_audit.log_event('FARE_ATTRIBUTES', 'UPDATE_TARIFF', TO_CHAR(p_fare_id), pkg_bft_audit.c_denied, 'Price above cap ' || v_max);
        RAISE_APPLICATION_ERROR(-20010, 'Price ' || p_new_price || ' RWF is above the allowed maximum of ' || v_max || ' RWF.');
    END IF;

    SELECT price INTO v_old FROM fare_attributes WHERE fare_id = p_fare_id FOR UPDATE;   -- lock the row
    UPDATE fare_attributes SET price = p_new_price WHERE fare_id = p_fare_id;
    pkg_bft_audit.log_event('FARE_ATTRIBUTES', 'UPDATE_TARIFF', TO_CHAR(p_fare_id), pkg_bft_audit.c_allowed, v_old || ' -> ' || p_new_price || ' RWF');
EXCEPTION
    WHEN NO_DATA_FOUND THEN
        pkg_bft_audit.log_event('FARE_ATTRIBUTES', 'UPDATE_TARIFF', TO_CHAR(p_fare_id), pkg_bft_audit.c_denied, 'Unknown fare');
        RAISE_APPLICATION_ERROR(-20009, 'Unknown fare id: ' || p_fare_id);
    WHEN OTHERS THEN
        IF SQLCODE BETWEEN -20999 AND -20000 THEN RAISE; END IF;
        RAISE_APPLICATION_ERROR(-20099, 'prc_update_tariff failed: ' || SQLERRM);
END prc_update_tariff;
/
SHOW ERRORS
