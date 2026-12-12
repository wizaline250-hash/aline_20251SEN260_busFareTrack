/* =============================================================================
   Name:         Uwimana Aline
   Student ID:   20251SEN260
   Group:        B
   Project:      busFareTrack (Public Bus Trip and Fare/Revenue Monitor)
   PDB / Schema: b_20251sen260_aline_bft_db / ALINE_ADMIN
   Script:       plsql/packages/02_pkg_bft_revenue.sql
   Purpose:      Package PKG_BFT_REVENUE: the daily revenue cycle. Public: record_fare, close_day, get_route_revenue, get_expected_revenue. Private: day_is_closed (hidden helper).
   ============================================================================= */


CREATE OR REPLACE PACKAGE pkg_bft_revenue AS
    FUNCTION get_route_revenue (
        p_route_id IN routes.route_id%TYPE,
        p_day      IN DATE
    ) RETURN NUMBER;

    FUNCTION get_expected_revenue (
        p_route_id IN routes.route_id%TYPE,
        p_day      IN DATE
    ) RETURN NUMBER;

    -- Records one tap. The amount comes from the official tariff, never from the caller.
    PROCEDURE record_fare (
        p_run_id    IN  trip_runs.run_id%TYPE,
        p_card_hash IN  fare_transactions.card_hash%TYPE,
        p_channel   IN  fare_transactions.payment_channel%TYPE DEFAULT 'TAP_AND_GO',
        p_txn_id    OUT fare_transactions.txn_id%TYPE
    );

    -- Closes one business day: totals per route+bus, alerts for shortfalls. p_alerts_raised OUT = number of alerts.
    PROCEDURE close_day (
        p_day           IN  DATE,
        p_alerts_raised OUT NUMBER
    );
END pkg_bft_revenue;
/

CREATE OR REPLACE PACKAGE BODY pkg_bft_revenue AS

    -- ---------- private: not visible outside the package ----------
    FUNCTION day_is_closed (
        p_day        IN DATE,
        p_route_id   IN routes.route_id%TYPE,
        p_vehicle_id IN vehicles.vehicle_id%TYPE
    ) RETURN BOOLEAN IS
        v_cnt NUMBER;
    BEGIN
        SELECT COUNT(*) INTO v_cnt FROM daily_revenue
         WHERE revenue_date = TRUNC(p_day) AND route_id = p_route_id AND vehicle_id = p_vehicle_id AND is_closed = 'Y';
        RETURN v_cnt > 0;
    END day_is_closed;

    -- ---------- public ----------
    FUNCTION get_route_revenue (
        p_route_id IN routes.route_id%TYPE,
        p_day      IN DATE
    ) RETURN NUMBER IS
        v_total NUMBER;
    BEGIN
        SELECT NVL(SUM(ft.amount_rwf), 0)
          INTO v_total
          FROM fare_transactions ft
          JOIN trip_runs tr ON tr.run_id = ft.run_id
          JOIN trips t      ON t.trip_id = tr.trip_id
         WHERE t.route_id = p_route_id AND tr.run_date = TRUNC(p_day) AND ft.txn_status = 'VALID';
        RETURN v_total;
    EXCEPTION
        WHEN OTHERS THEN
            RAISE_APPLICATION_ERROR(-20099, 'get_route_revenue failed: ' || SQLERRM);
    END get_route_revenue;

    FUNCTION get_expected_revenue (
        p_route_id IN routes.route_id%TYPE,
        p_day      IN DATE
    ) RETURN NUMBER IS
        v_total NUMBER;
    BEGIN
        SELECT NVL(SUM(tr.expected_revenue_rwf), 0)
          INTO v_total
          FROM trip_runs tr
          JOIN trips t ON t.trip_id = tr.trip_id
         WHERE t.route_id = p_route_id AND tr.run_date = TRUNC(p_day) AND tr.run_status <> 'CANCELLED';
        RETURN v_total;
    EXCEPTION
        WHEN OTHERS THEN
            RAISE_APPLICATION_ERROR(-20099, 'get_expected_revenue failed: ' || SQLERRM);
    END get_expected_revenue;

    PROCEDURE record_fare (
        p_run_id    IN  trip_runs.run_id%TYPE,
        p_card_hash IN  fare_transactions.card_hash%TYPE,
        p_channel   IN  fare_transactions.payment_channel%TYPE DEFAULT 'TAP_AND_GO',
        p_txn_id    OUT fare_transactions.txn_id%TYPE
    ) IS
        v_route_id   routes.route_id%TYPE;
        v_vehicle_id vehicles.vehicle_id%TYPE;
        v_run_date   trip_runs.run_date%TYPE;
        v_status     trip_runs.run_status%TYPE;
        v_fare_id    fare_attributes.fare_id%TYPE;
        v_amount     fare_attributes.price%TYPE;
        v_channel    fare_transactions.payment_channel%TYPE := UPPER(REPLACE(TRIM(p_channel), ' ', '_'));
        v_max        NUMBER := TO_NUMBER(fn_get_setting('MAX_FARE_RWF'));
        e_denied     EXCEPTION;
        v_msg        VARCHAR2(200);
        v_code       NUMBER;
    BEGIN
        p_txn_id := NULL;
        BEGIN
            SELECT t.route_id, tr.vehicle_id, tr.run_date, tr.run_status
              INTO v_route_id, v_vehicle_id, v_run_date, v_status
              FROM trip_runs tr JOIN trips t ON t.trip_id = tr.trip_id
             WHERE tr.run_id = p_run_id;
        EXCEPTION
            WHEN NO_DATA_FOUND THEN
                v_code := -20001; v_msg := 'Unknown trip run: ' || p_run_id; RAISE e_denied;
        END;

        IF p_card_hash IS NULL OR TRIM(p_card_hash) IS NULL THEN
            v_code := -20004; v_msg := 'Card hash is required.'; RAISE e_denied;
        ELSIF v_status = 'CANCELLED' THEN
            v_code := -20002; v_msg := 'Trip run ' || p_run_id || ' is cancelled.'; RAISE e_denied;
        ELSIF fn_is_vehicle_in_service(v_vehicle_id) = 'N' THEN
            v_code := -20002; v_msg := 'Vehicle ' || v_vehicle_id || ' is not IN_SERVICE.'; RAISE e_denied;
        ELSIF day_is_closed(v_run_date, v_route_id, v_vehicle_id) THEN
            v_code := -20003; v_msg := 'Day ' || TO_CHAR(v_run_date, 'YYYY-MM-DD') || ' is already closed for this bus and route.'; RAISE e_denied;
        END IF;

        v_amount := fn_get_route_fare(v_route_id);
        IF v_amount > v_max THEN
            v_code := -20010; v_msg := 'Fare ' || v_amount || ' RWF is above the maximum of ' || v_max || ' RWF.'; RAISE e_denied;
        END IF;

        SELECT MIN(fr.fare_id) INTO v_fare_id FROM fare_rules fr WHERE fr.route_id = v_route_id;

        INSERT INTO fare_transactions (run_id, fare_id, card_hash, validation_time, amount_rwf, payment_channel)
        VALUES (p_run_id, v_fare_id, TRIM(p_card_hash), SYSTIMESTAMP, v_amount, v_channel)
        RETURNING txn_id INTO p_txn_id;

        pkg_bft_audit.log_event('FARE_TRANSACTIONS', 'RECORD_FARE', TO_CHAR(p_run_id), pkg_bft_audit.c_allowed, 'Recorded ' || v_amount || ' RWF');
    EXCEPTION
        WHEN e_denied THEN
            pkg_bft_audit.log_event('FARE_TRANSACTIONS', 'RECORD_FARE', TO_CHAR(p_run_id), pkg_bft_audit.c_denied, v_msg);
            RAISE_APPLICATION_ERROR(v_code, v_msg);
        WHEN DUP_VAL_ON_INDEX THEN
            pkg_bft_audit.log_event('FARE_TRANSACTIONS', 'RECORD_FARE', TO_CHAR(p_run_id), pkg_bft_audit.c_denied, 'Duplicate tap');
            RAISE_APPLICATION_ERROR(-20014, 'Duplicate tap: this card was already recorded on this run at this second.');
        WHEN OTHERS THEN
            IF SQLCODE BETWEEN -20999 AND -20000 THEN RAISE; END IF;
            pkg_bft_audit.log_event('FARE_TRANSACTIONS', 'RECORD_FARE', TO_CHAR(p_run_id), pkg_bft_audit.c_denied, SQLERRM);
            RAISE_APPLICATION_ERROR(-20099, 'record_fare failed: ' || SQLERRM);
    END record_fare;

    PROCEDURE close_day (
        p_day           IN  DATE,
        p_alerts_raised OUT NUMBER
    ) IS
        -- explicit cursor: one row per route+bus for the day
        CURSOR cur_groups (cp_day DATE) IS
            SELECT t.route_id,
                   tr.vehicle_id,
                   COUNT(tr.run_id)                    AS run_cnt,
                   SUM(tr.expected_revenue_rwf)        AS exp_rev,
                   NVL(SUM(f.collected), 0)            AS act_rev,
                   NVL(SUM(f.taps), 0)                 AS tap_cnt
              FROM trip_runs tr
              JOIN trips t ON t.trip_id = tr.trip_id
              LEFT JOIN (SELECT run_id, SUM(amount_rwf) AS collected, COUNT(*) AS taps
                           FROM fare_transactions WHERE txn_status = 'VALID' GROUP BY run_id) f ON f.run_id = tr.run_id
             WHERE tr.run_date = cp_day AND tr.run_status <> 'CANCELLED'
             GROUP BY t.route_id, tr.vehicle_id;

        TYPE t_groups IS TABLE OF cur_groups%ROWTYPE;
        v_rows      t_groups;
        c_batch     CONSTANT PLS_INTEGER := 100;           -- bulk fetch size
        v_high      NUMBER := TO_NUMBER(fn_get_setting('ALERT_HIGH_PCT'));
        v_medium    NUMBER := TO_NUMBER(fn_get_setting('ALERT_MEDIUM_PCT'));
        v_day       DATE := TRUNC(p_day);
        v_closed    NUMBER;
        v_pct       NUMBER;
        v_sev       revenue_alerts.severity%TYPE;
        v_found     BOOLEAN := FALSE;
    BEGIN
        p_alerts_raised := 0;
        SAVEPOINT sp_close_day;                            -- all-or-nothing: any error rolls back to here

        SELECT COUNT(*) INTO v_closed FROM daily_revenue WHERE revenue_date = v_day AND is_closed = 'Y';
        IF v_closed > 0 THEN
            pkg_bft_audit.log_event('DAILY_REVENUE', 'CLOSE_DAY', TO_CHAR(v_day, 'YYYY-MM-DD'), pkg_bft_audit.c_denied, 'Day already closed');
            RAISE_APPLICATION_ERROR(-20003, 'Day ' || TO_CHAR(v_day, 'YYYY-MM-DD') || ' is already closed.');
        END IF;

        OPEN cur_groups(v_day);
        LOOP
            FETCH cur_groups BULK COLLECT INTO v_rows LIMIT c_batch;   -- many rows per round trip instead of one
            EXIT WHEN v_rows.COUNT = 0;
            v_found := TRUE;
            FOR i IN 1 .. v_rows.COUNT LOOP
                MERGE INTO daily_revenue d
                USING (SELECT v_day AS rev_day, v_rows(i).route_id AS rt, v_rows(i).vehicle_id AS vh FROM dual) s
                   ON (d.revenue_date = s.rev_day AND d.route_id = s.rt AND d.vehicle_id = s.vh)
                 WHEN MATCHED THEN UPDATE SET
                      d.trip_count = v_rows(i).run_cnt, d.validation_count = v_rows(i).tap_cnt,
                      d.expected_revenue_rwf = v_rows(i).exp_rev, d.actual_revenue_rwf = v_rows(i).act_rev,
                      d.variance_rwf = v_rows(i).act_rev - v_rows(i).exp_rev, d.is_closed = 'Y', d.closed_at = SYSTIMESTAMP
                 WHEN NOT MATCHED THEN INSERT
                      (revenue_date, route_id, vehicle_id, trip_count, validation_count, expected_revenue_rwf, actual_revenue_rwf, variance_rwf, is_closed, closed_at)
                      VALUES (v_day, v_rows(i).route_id, v_rows(i).vehicle_id, v_rows(i).run_cnt, v_rows(i).tap_cnt, v_rows(i).exp_rev,
                              v_rows(i).act_rev, v_rows(i).act_rev - v_rows(i).exp_rev, 'Y', SYSTIMESTAMP);

                IF v_rows(i).exp_rev > 0 AND v_rows(i).act_rev < v_rows(i).exp_rev THEN
                    v_pct := (v_rows(i).exp_rev - v_rows(i).act_rev) / v_rows(i).exp_rev * 100;
                    IF v_pct >= v_high THEN v_sev := 'HIGH';
                    ELSIF v_pct >= v_medium THEN v_sev := 'MEDIUM';
                    ELSE v_sev := NULL;
                    END IF;
                    IF v_sev IS NOT NULL THEN
                        INSERT INTO revenue_alerts (alert_date, route_id, vehicle_id, expected_revenue_rwf, actual_revenue_rwf, shortfall_rwf, severity, notes)
                        VALUES (v_day, v_rows(i).route_id, v_rows(i).vehicle_id, v_rows(i).exp_rev, v_rows(i).act_rev,
                                v_rows(i).exp_rev - v_rows(i).act_rev, v_sev, 'Shortfall of ' || ROUND(v_pct, 1) || '% found by close_day');
                        p_alerts_raised := p_alerts_raised + 1;
                    END IF;
                END IF;
            END LOOP;
        END LOOP;
        CLOSE cur_groups;

        IF NOT v_found THEN
            pkg_bft_audit.log_event('DAILY_REVENUE', 'CLOSE_DAY', TO_CHAR(v_day, 'YYYY-MM-DD'), pkg_bft_audit.c_denied, 'No trip runs on this date');
            RAISE_APPLICATION_ERROR(-20013, 'No trip runs found for ' || TO_CHAR(v_day, 'YYYY-MM-DD') || '.');
        END IF;

        pkg_bft_audit.log_event('DAILY_REVENUE', 'CLOSE_DAY', TO_CHAR(v_day, 'YYYY-MM-DD'), pkg_bft_audit.c_allowed, p_alerts_raised || ' alert(s) raised');
        -- no COMMIT here: the calling program (or the test script) decides when the unit of work is final
    EXCEPTION
        WHEN OTHERS THEN
            IF cur_groups%ISOPEN THEN CLOSE cur_groups; END IF;
            ROLLBACK TO sp_close_day;
            IF SQLCODE BETWEEN -20999 AND -20000 THEN RAISE; END IF;
            RAISE_APPLICATION_ERROR(-20099, 'close_day failed: ' || SQLERRM);
    END close_day;
END pkg_bft_revenue;
/
SHOW ERRORS
