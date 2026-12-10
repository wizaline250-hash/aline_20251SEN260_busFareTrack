-- =============================================================================
-- Project: busFareTrack (Kigali Transit & Bus Fare Monitoring System)
-- PDB:     b_20251sen260_aline_bft_db
-- Schema:  ALINE_ADMIN
-- File:    database/plsql/02_pkg_bft_fare_mgmt.sql
-- Purpose: Core PL/SQL package for fare lookup, corridor pricing, and updates
-- =============================================================================

SET SERVEROUTPUT ON;

CREATE OR REPLACE PACKAGE pkg_bft_fare_mgmt AS
    -- Custom business exceptions
    e_route_not_found   EXCEPTION;
    e_invalid_tariff    EXCEPTION;
    PRAGMA EXCEPTION_INIT(e_route_not_found, -20020);
    PRAGMA EXCEPTION_INIT(e_invalid_tariff,  -20021);

    -- Function: Get official RWF fare for a given route_id
    FUNCTION get_route_fare_rwf (
        p_route_id IN routes.route_id%TYPE
    ) RETURN NUMBER;

    -- Function: Calculate total multi-leg commuter fare with transfer discount
    FUNCTION calc_commuter_trip_cost (
        p_route_1_id IN routes.route_id%TYPE,
        p_route_2_id IN routes.route_id%TYPE DEFAULT NULL
    ) RETURN NUMBER;

    -- Procedure: Adjust tariff price for a fare_id with validation & audit trail
    PROCEDURE update_tariff_price (
        p_fare_id   IN fare_attributes.fare_id%TYPE,
        p_new_price IN fare_attributes.price%TYPE
    );

    -- Procedure: Print formatted Kigali corridor fare report to DBMS_OUTPUT
    PROCEDURE print_agency_fare_report (
        p_agency_id IN agency.agency_id%TYPE
    );
END pkg_bft_fare_mgmt;
/

CREATE OR REPLACE PACKAGE BODY pkg_bft_fare_mgmt AS

    FUNCTION get_route_fare_rwf (
        p_route_id IN routes.route_id%TYPE
    ) RETURN NUMBER IS
        v_price fare_attributes.price%TYPE;
    BEGIN
        SELECT fa.price
          INTO v_price
          FROM fare_rules fr
          JOIN fare_attributes fa ON fa.fare_id = fr.fare_id
         WHERE fr.route_id = p_route_id
           AND FETCH FIRST 1 ROWS ONLY IS NOT NULL OR ROWNUM = 1;

        RETURN v_price;
    EXCEPTION
        WHEN NO_DATA_FOUND THEN
            RAISE_APPLICATION_ERROR(-20020, 'No active tariff rule found for route_id: ' || p_route_id);
    END get_route_fare_rwf;

    FUNCTION calc_commuter_trip_cost (
        p_route_1_id IN routes.route_id%TYPE,
        p_route_2_id IN routes.route_id%TYPE DEFAULT NULL
    ) RETURN NUMBER IS
        v_fare_1     NUMBER(10, 2);
        v_fare_2     NUMBER(10, 2) := 0;
        v_transfers  fare_attributes.transfers%TYPE := 0;
    BEGIN
        SELECT fa.price, NVL(fa.transfers, 0)
          INTO v_fare_1, v_transfers
          FROM fare_rules fr
          JOIN fare_attributes fa ON fa.fare_id = fr.fare_id
         WHERE fr.route_id = p_route_1_id
           AND ROWNUM = 1;

        IF p_route_2_id IS NOT NULL THEN
            v_fare_2 := get_route_fare_rwf(p_route_2_id);
            -- Apply 50% transfer discount if first leg permits at least 1 transfer
            IF v_transfers >= 1 THEN
                v_fare_2 := ROUND(v_fare_2 * 0.50, 2);
            END IF;
        END IF;

        RETURN v_fare_1 + v_fare_2;
    EXCEPTION
        WHEN NO_DATA_FOUND THEN
            RAISE_APPLICATION_ERROR(-20020, 'Unable to price journey: missing route tariff.');
    END calc_commuter_trip_cost;

    PROCEDURE update_tariff_price (
        p_fare_id   IN fare_attributes.fare_id%TYPE,
        p_new_price IN fare_attributes.price%TYPE
    ) IS
    BEGIN
        IF p_new_price IS NULL OR p_new_price <= 0 THEN
            RAISE_APPLICATION_ERROR(-20021, 'Tariff price must be greater than 0 RWF.');
        END IF;

        UPDATE fare_attributes
           SET price = p_new_price,
               effective_from = TRUNC(SYSDATE)
         WHERE fare_id = p_fare_id;

        IF SQL%ROWCOUNT = 0 THEN
            RAISE_APPLICATION_ERROR(-20020, 'Fare ID not found: ' || p_fare_id);
        END IF;

        COMMIT;
        DBMS_OUTPUT.PUT_LINE('Updated ' || p_fare_id || ' to ' || p_new_price || ' RWF (logged in FARE_AUDIT_LOG).');
    END update_tariff_price;

    PROCEDURE print_agency_fare_report (
        p_agency_id IN agency.agency_id%TYPE
    ) IS
        CURSOR c_routes IS
            SELECT r.route_short_name,
                   r.route_long_name,
                   fa.price AS fare_rwf,
                   NVL(fa.transfers, 0) AS transfers
              FROM routes r
              JOIN fare_rules fr ON fr.route_id = r.route_id
              JOIN fare_attributes fa ON fa.fare_id = fr.fare_id
             WHERE r.agency_id = p_agency_id
             ORDER BY r.route_short_name;

        v_found BOOLEAN := FALSE;
    BEGIN
        DBMS_OUTPUT.PUT_LINE('--- KIGALI FARE REPORT FOR OPERATOR: ' || p_agency_id || ' ---');
        FOR rec IN c_routes LOOP
            v_found := TRUE;
            DBMS_OUTPUT.PUT_LINE(
                'Route ' || rec.route_short_name || ' (' || rec.route_long_name || '): ' ||
                rec.fare_rwf || ' RWF | Transfers allowed: ' || rec.transfers
            );
        END LOOP;

        IF NOT v_found THEN
            DBMS_OUTPUT.PUT_LINE('No routes/fares configured for agency: ' || p_agency_id);
        END IF;
    END print_agency_fare_report;

END pkg_bft_fare_mgmt;
/

SHOW ERRORS PACKAGE pkg_bft_fare_mgmt;
SHOW ERRORS PACKAGE BODY pkg_bft_fare_mgmt;

-- Quick functional test & audit verification
BEGIN
    pkg_bft_fare_mgmt.print_agency_fare_report('KBS');
    DBMS_OUTPUT.PUT_LINE('2-Leg Transfer Fare (RT_101 -> RT_102): ' ||
        pkg_bft_fare_mgmt.calc_commuter_trip_cost('RT_101', 'RT_102') || ' RWF');
    pkg_bft_fare_mgmt.update_tariff_price('FARE_Z1', 260.00);
    pkg_bft_fare_mgmt.update_tariff_price('FARE_Z1', 250.00);
END;
/

SELECT audit_id, fare_id, agency_id, action_type, old_price_rwf, new_price_rwf, changed_by
FROM fare_audit_log
ORDER BY audit_id;
