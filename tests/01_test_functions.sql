/* =============================================================================
   Name:         Uwimana Aline
   Student ID:   20251SEN260
   Group:        B
   Project:      busFareTrack (Public Bus Trip and Fare/Revenue Monitor)
   PDB / Schema: b_20251sen260_aline_bft_db / ALINE_ADMIN
   Script:       tests/01_test_functions.sql
   Purpose:      Tests for FN_GET_SETTING, FN_GET_ROUTE_FARE, FN_IS_VEHICLE_IN_SERVICE (normal, edge, invalid).
   ============================================================================= */


SET SERVEROUTPUT ON
DECLARE
    v VARCHAR2(100);
BEGIN
    -- normal inputs
    prc_test_log('F01', 'fn_get_route_fare(101) = fare tier 0',       '220', TO_CHAR(fn_get_route_fare(101)));
    prc_test_log('F02', 'fn_get_route_fare(102) = fare tier 1',       '517', TO_CHAR(fn_get_route_fare(102)));
    prc_test_log('F03', 'fn_get_setting(MAX_FARE_RWF)',               '1000', fn_get_setting('MAX_FARE_RWF'));
    prc_test_log('F04', 'fn_is_vehicle_in_service(1) bus in service', 'Y', fn_is_vehicle_in_service(1));
    -- edge cases
    prc_test_log('F05', 'fn_get_setting is case/space tolerant',      '30', fn_get_setting('  alert_high_pct '));
    prc_test_log('F06', 'fn_is_vehicle_in_service(7) MAINTENANCE',    'N', fn_is_vehicle_in_service(7));
    prc_test_log('F07', 'fn_is_vehicle_in_service(23) OUT_OF_SERVICE','N', fn_is_vehicle_in_service(23));
    -- invalid inputs -> expected Oracle/application error code
    BEGIN v := TO_CHAR(fn_get_route_fare(999999)); EXCEPTION WHEN OTHERS THEN v := TO_CHAR(SQLCODE); END;
    prc_test_log('F08', 'fn_get_route_fare(unknown route) -> ORA-20011', '-20011', v);
    BEGIN v := TO_CHAR(fn_get_route_fare(NULL)); EXCEPTION WHEN OTHERS THEN v := TO_CHAR(SQLCODE); END;
    prc_test_log('F09', 'fn_get_route_fare(NULL) -> ORA-20011', '-20011', v);
    BEGIN v := fn_get_setting('NO_SUCH_KEY'); EXCEPTION WHEN OTHERS THEN v := TO_CHAR(SQLCODE); END;
    prc_test_log('F10', 'fn_get_setting(unknown key) -> ORA-20012', '-20012', v);
    BEGIN v := fn_is_vehicle_in_service(99999); EXCEPTION WHEN OTHERS THEN v := TO_CHAR(SQLCODE); END;
    prc_test_log('F11', 'fn_is_vehicle_in_service(unknown) -> ORA-20005', '-20005', v);
END;
/
SELECT test_id, description, expected, actual, status FROM test_results WHERE test_id LIKE 'F%' ORDER BY test_id;
