/* =============================================================================
   Name:         Uwimana Aline
   Student ID:   20251SEN260
   Group:        B
   Project:      busFareTrack (Public Bus Trip and Fare/Revenue Monitor)
   PDB / Schema: b_20251sen260_aline_bft_db / ALINE_ADMIN
   Script:       plsql/functions/01_fn_get_setting.sql
   Purpose:      Function FN_GET_SETTING: reads a parameter from SETTINGS so thresholds are never hard-coded.
   ============================================================================= */


CREATE OR REPLACE FUNCTION fn_get_setting (
    p_key IN settings.setting_key%TYPE
) RETURN settings.setting_value%TYPE IS
    v_value settings.setting_value%TYPE;
BEGIN
    SELECT setting_value INTO v_value FROM settings WHERE setting_key = UPPER(TRIM(p_key));
    RETURN v_value;
EXCEPTION
    WHEN NO_DATA_FOUND THEN
        RAISE_APPLICATION_ERROR(-20012, 'Setting not found: ' || p_key || '. Add it to the SETTINGS table.');
    WHEN OTHERS THEN
        IF SQLCODE BETWEEN -20999 AND -20000 THEN RAISE; END IF;
        RAISE_APPLICATION_ERROR(-20099, 'fn_get_setting failed: ' || SQLERRM);
END fn_get_setting;
/
SHOW ERRORS
