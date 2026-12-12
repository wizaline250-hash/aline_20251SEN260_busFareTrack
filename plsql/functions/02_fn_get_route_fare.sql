/* =============================================================================
   Name:         Uwimana Aline
   Student ID:   20251SEN260
   Group:        B
   Project:      busFareTrack (Public Bus Trip and Fare/Revenue Monitor)
   PDB / Schema: b_20251sen260_aline_bft_db / ALINE_ADMIN
   Script:       plsql/functions/02_fn_get_route_fare.sql
   Purpose:      Function FN_GET_ROUTE_FARE: official RWF fare of a route (lookup used by record_fare, reports and SQL).
   ============================================================================= */


CREATE OR REPLACE FUNCTION fn_get_route_fare (
    p_route_id IN routes.route_id%TYPE
) RETURN fare_attributes.price%TYPE IS
    v_price fare_attributes.price%TYPE;
BEGIN
    IF p_route_id IS NULL THEN
        RAISE_APPLICATION_ERROR(-20011, 'Route id is required.');
    END IF;

    -- deterministic when a route has several fare tiers: the lowest fare_id wins
    SELECT fa.price
      INTO v_price
      FROM fare_rules fr
      JOIN fare_attributes fa ON fa.fare_id = fr.fare_id
     WHERE fr.route_id = p_route_id
     ORDER BY fr.fare_id
     FETCH FIRST 1 ROWS ONLY;

    RETURN v_price;
EXCEPTION
    WHEN NO_DATA_FOUND THEN
        RAISE_APPLICATION_ERROR(-20011, 'No tariff found for route ' || p_route_id || '.');
    WHEN OTHERS THEN
        IF SQLCODE BETWEEN -20999 AND -20000 THEN RAISE; END IF;
        RAISE_APPLICATION_ERROR(-20099, 'fn_get_route_fare failed: ' || SQLERRM);
END fn_get_route_fare;
/
SHOW ERRORS
