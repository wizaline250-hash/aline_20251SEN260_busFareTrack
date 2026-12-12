-- =============================================================================
-- File:    database/plsql/01_bus_revenue_pkg.sql
-- Purpose: bus_revenue_pkg (record_fare, close_day, get_route_revenue,
--          get_expected_revenue), custom exceptions, and guard/audit triggers
-- =============================================================================

SET SERVEROUTPUT ON;

CREATE OR REPLACE PACKAGE bus_revenue_pkg AS
    -- Custom error codes (-20001 to -20099)
    c_err_unknown_vehicle  CONSTANT NUMBER := -20001;
    c_err_vehicle_inactive CONSTANT NUMBER := -20002;
    c_err_closed_day       CONSTANT NUMBER := -20003;
    c_err_invalid_amount   CONSTANT NUMBER := -20004;

    e_unknown_vehicle      EXCEPTION;
    e_vehicle_inactive     EXCEPTION;
    e_closed_day           EXCEPTION;
    e_invalid_amount       EXCEPTION;

    PRAGMA EXCEPTION_INIT(e_unknown_vehicle,  -20001);
    PRAGMA EXCEPTION_INIT(e_vehicle_inactive, -20002);
    PRAGMA EXCEPTION_INIT(e_closed_day,       -20003);
    PRAGMA EXCEPTION_INIT(e_invalid_amount,   -20004);

    FUNCTION get_route_revenue (
        p_route_id IN routes.route_id%TYPE,
        p_day      IN DATE
    ) RETURN NUMBER;

    FUNCTION get_expected_revenue (
        p_route_id IN routes.route_id%TYPE,
        p_day      IN DATE
    ) RETURN NUMBER;

    PROCEDURE record_fare (
        p_trip_id         IN trips.trip_id%TYPE,
        p_card_hash       IN fare_transactions.card_hash%TYPE,
        p_fare_amount_rwf IN fare_transactions.fare_amount_rwf%TYPE,
        p_channel         IN fare_transactions.payment_channel%TYPE DEFAULT 'TAP_AND_GO'
    );

    PROCEDURE close_day (
        p_day IN DATE
    );
END bus_revenue_pkg;
/

CREATE OR REPLACE PACKAGE BODY bus_revenue_pkg AS

    PROCEDURE log_audit (
        p_object_name VARCHAR2,
        p_action_type VARCHAR2,
        p_target_key  VARCHAR2,
        p_was_allowed CHAR,
        p_detail      VARCHAR2
    ) IS
        PRAGMA AUTONOMOUS_TRANSACTION;
    BEGIN
        INSERT INTO audit_log (object_name, action_type, target_key, was_allowed, detail_message)
        VALUES (p_object_name, p_action_type, p_target_key, p_was_allowed, SUBSTR(p_detail, 1, 255));
        COMMIT;
    END log_audit;

    FUNCTION get_route_revenue (
        p_route_id IN routes.route_id%TYPE,
        p_day      IN DATE
    ) RETURN NUMBER IS
        v_actual NUMBER(12, 2);
    BEGIN
        SELECT NVL(SUM(ft.fare_amount_rwf), 0)
          INTO v_actual
          FROM fare_transactions ft
          JOIN trips tr ON ft.trip_id = tr.trip_id
         WHERE tr.route_id = p_route_id
           AND tr.trip_date = TRUNC(p_day)
           AND ft.txn_status = 'VALID';

        RETURN v_actual;
    END get_route_revenue;

    FUNCTION get_expected_revenue (
        p_route_id IN routes.route_id%TYPE,
        p_day      IN DATE
    ) RETURN NUMBER IS
        v_expected NUMBER(12, 2);
    BEGIN
        SELECT NVL(SUM(tr.expected_fare_rwf), 0)
          INTO v_expected
          FROM trips tr
         WHERE tr.route_id = p_route_id
           AND tr.trip_date = TRUNC(p_day)
           AND tr.trip_status <> 'CANCELLED';

        RETURN v_expected;
    END get_expected_revenue;

    PROCEDURE record_fare (
        p_trip_id         IN trips.trip_id%TYPE,
        p_card_hash       IN fare_transactions.card_hash%TYPE,
        p_fare_amount_rwf IN fare_transactions.fare_amount_rwf%TYPE,
        p_channel         IN fare_transactions.payment_channel%TYPE DEFAULT 'TAP_AND_GO'
    ) IS
        v_vehicle_id  vehicles.vehicle_id%TYPE;
        v_veh_status  vehicles.status%TYPE;
        v_trip_date   trips.trip_date%TYPE;
        v_closed_cnt  NUMBER;
    BEGIN
        IF p_fare_amount_rwf IS NULL OR p_fare_amount_rwf <= 0 OR p_fare_amount_rwf > 5000 THEN
            log_audit('FARE_TRANSACTIONS', 'RECORD_FARE', p_trip_id, 'N', 'Invalid fare amount: ' || p_fare_amount_rwf);
            RAISE_APPLICATION_ERROR(c_err_invalid_amount, 'Invalid fare amount (must be > 0 and <= 5000 RWF).');
        END IF;

        BEGIN
            SELECT tr.vehicle_id, tr.trip_date, v.status
              INTO v_vehicle_id, v_trip_date, v_veh_status
              FROM trips tr
              JOIN vehicles v ON tr.vehicle_id = v.vehicle_id
             WHERE tr.trip_id = p_trip_id;
        EXCEPTION
            WHEN NO_DATA_FOUND THEN
                log_audit('FARE_TRANSACTIONS', 'RECORD_FARE', p_trip_id, 'N', 'Unknown trip or vehicle for trip_id=' || p_trip_id);
                RAISE_APPLICATION_ERROR(c_err_unknown_vehicle, 'Unknown trip/vehicle reference: ' || p_trip_id);
        END;

        IF v_veh_status <> 'IN_SERVICE' THEN
            log_audit('FARE_TRANSACTIONS', 'RECORD_FARE', p_trip_id, 'N', 'Vehicle ' || v_vehicle_id || ' status is ' || v_veh_status);
            RAISE_APPLICATION_ERROR(c_err_vehicle_inactive, 'Vehicle ' || v_vehicle_id || ' is not IN_SERVICE (' || v_veh_status || ').');
        END IF;

        SELECT COUNT(*)
          INTO v_closed_cnt
          FROM daily_revenue
         WHERE revenue_date = TRUNC(v_trip_date)
           AND vehicle_id = v_vehicle_id
           AND is_closed = 'Y';

        IF v_closed_cnt > 0 THEN
            log_audit('FARE_TRANSACTIONS', 'RECORD_FARE', p_trip_id, 'N', 'Day already closed for ' || TO_CHAR(v_trip_date, 'YYYY-MM-DD'));
            RAISE_APPLICATION_ERROR(c_err_closed_day, 'Cannot record fare on a closed day: ' || TO_CHAR(v_trip_date, 'YYYY-MM-DD'));
        END IF;

        INSERT INTO fare_transactions (trip_id, card_hash, fare_amount_rwf, payment_channel, txn_status)
        VALUES (p_trip_id, p_card_hash, p_fare_amount_rwf, p_channel, 'VALID');

        log_audit('FARE_TRANSACTIONS', 'RECORD_FARE', p_trip_id, 'Y', 'Recorded ' || p_fare_amount_rwf || ' RWF on ' || v_vehicle_id);
    END record_fare;

    PROCEDURE close_day (
        p_day IN DATE
    ) IS
        CURSOR c_groups IS
            SELECT tr.route_id,
                   tr.vehicle_id,
                   COUNT(DISTINCT tr.trip_id) AS trip_cnt,
                   COUNT(ft.txn_id)           AS txn_cnt,
                   NVL(SUM(DISTINCT tr.expected_fare_rwf), 0) AS exp_rev,
                   NVL(SUM(CASE WHEN ft.txn_status = 'VALID' THEN ft.fare_amount_rwf ELSE 0 END), 0) AS act_rev
              FROM trips tr
              LEFT JOIN fare_transactions ft ON ft.trip_id = tr.trip_id
             WHERE tr.trip_date = TRUNC(p_day)
             GROUP BY tr.route_id, tr.vehicle_id;

        v_var NUMBER(12, 2);
        v_sev VARCHAR2(15);
    BEGIN
        FOR r IN c_groups LOOP
            v_var := r.act_rev - r.exp_rev;

            MERGE INTO daily_revenue d
            USING (SELECT TRUNC(p_day) AS rev_day, r.route_id AS rt_id, r.vehicle_id AS vh_id FROM dual) s
            ON (d.revenue_date = s.rev_day AND d.route_id = s.rt_id AND d.vehicle_id = s.vh_id)
            WHEN MATCHED THEN
                UPDATE SET d.trip_count = r.trip_cnt,
                           d.validation_count = r.txn_cnt,
                           d.expected_revenue_rwf = r.exp_rev,
                           d.actual_revenue_rwf = r.act_rev,
                           d.variance_rwf = v_var,
                           d.is_closed = 'Y',
                           d.closed_at = SYSTIMESTAMP
            WHEN NOT MATCHED THEN
                INSERT (revenue_date, route_id, vehicle_id, trip_count, validation_count, expected_revenue_rwf, actual_revenue_rwf, variance_rwf, is_closed, closed_at)
                VALUES (TRUNC(p_day), r.route_id, r.vehicle_id, r.trip_cnt, r.txn_cnt, r.exp_rev, r.act_rev, v_var, 'Y', SYSTIMESTAMP);

            IF r.act_rev < r.exp_rev THEN
                IF (r.exp_rev - r.act_rev) >= (r.exp_rev * 0.30) THEN
                    v_sev := 'HIGH';
                ELSE
                    v_sev := 'MEDIUM';
                END IF;

                INSERT INTO revenue_alerts (
                    alert_date, route_id, vehicle_id, expected_revenue_rwf, actual_revenue_rwf, shortfall_rwf, severity, notes
                ) VALUES (
                    TRUNC(p_day), r.route_id, r.vehicle_id, r.exp_rev, r.act_rev, (r.exp_rev - r.act_rev), v_sev,
                    'Actual revenue below expected at close_day for ' || TO_CHAR(TRUNC(p_day), 'YYYY-MM-DD')
                );
            END IF;
        END LOOP;

        log_audit('DAILY_REVENUE', 'CLOSE_DAY', TO_CHAR(TRUNC(p_day), 'YYYY-MM-DD'), 'Y', 'Closed day and evaluated revenue alerts');
        COMMIT;
    END close_day;

END bus_revenue_pkg;
/

CREATE OR REPLACE TRIGGER trg_guard_fare_txn
BEFORE INSERT OR UPDATE OR DELETE ON fare_transactions
FOR EACH ROW
DECLARE
    v_trip_date  trips.trip_date%TYPE;
    v_vehicle_id vehicles.vehicle_id%TYPE;
    v_veh_status vehicles.status%TYPE;
    v_closed_cnt NUMBER;
BEGIN
    IF INSERTING OR UPDATING THEN
        SELECT tr.trip_date, tr.vehicle_id, v.status
          INTO v_trip_date, v_vehicle_id, v_veh_status
          FROM trips tr
          JOIN vehicles v ON tr.vehicle_id = v.vehicle_id
         WHERE tr.trip_id = :NEW.trip_id;

        IF v_veh_status <> 'IN_SERVICE' THEN
            RAISE_APPLICATION_ERROR(-20002, 'Trigger blocked fare: vehicle ' || v_vehicle_id || ' is ' || v_veh_status);
        END IF;

        SELECT COUNT(*)
          INTO v_closed_cnt
          FROM daily_revenue
         WHERE revenue_date = TRUNC(v_trip_date)
           AND vehicle_id = v_vehicle_id
           AND is_closed = 'Y';

        IF v_closed_cnt > 0 THEN
            RAISE_APPLICATION_ERROR(-20003, 'Trigger blocked change: day ' || TO_CHAR(v_trip_date, 'YYYY-MM-DD') || ' is closed.');
        END IF;
    ELSIF DELETING THEN
        SELECT tr.trip_date, tr.vehicle_id
          INTO v_trip_date, v_vehicle_id
          FROM trips tr
         WHERE tr.trip_id = :OLD.trip_id;

        SELECT COUNT(*)
          INTO v_closed_cnt
          FROM daily_revenue
         WHERE revenue_date = TRUNC(v_trip_date)
           AND vehicle_id = v_vehicle_id
           AND is_closed = 'Y';

        IF v_closed_cnt > 0 THEN
            RAISE_APPLICATION_ERROR(-20003, 'Trigger blocked delete: day ' || TO_CHAR(v_trip_date, 'YYYY-MM-DD') || ' is closed.');
        END IF;
    END IF;
END;
/

SHOW ERRORS PACKAGE bus_revenue_pkg;
SHOW ERRORS PACKAGE BODY bus_revenue_pkg;
SHOW ERRORS TRIGGER trg_guard_fare_txn;
