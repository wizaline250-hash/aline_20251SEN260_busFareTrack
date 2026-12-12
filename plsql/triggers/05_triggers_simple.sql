/* =============================================================================
   Name:         Uwimana Aline
   Student ID:   20251SEN260
   Group:        B
   Project:      busFareTrack (Public Bus Trip and Fare/Revenue Monitor)
   PDB / Schema: b_20251sen260_aline_bft_db / ALINE_ADMIN
   Script:       plsql/triggers/05_triggers_simple.sql
   Purpose:      Task 3: simple triggers. Three statement-level rule triggers (vehicles, fare_attributes, revenue_alerts) plus one row-level guard on fare_transactions (bus in service, day not closed).
   ============================================================================= */


CREATE OR REPLACE TRIGGER trg_vehicles_rule
BEFORE INSERT OR UPDATE OR DELETE ON vehicles
BEGIN
    prc_enforce_change_rule('VEHICLES', CASE WHEN INSERTING THEN 'INSERT' WHEN UPDATING THEN 'UPDATE' ELSE 'DELETE' END);
END trg_vehicles_rule;
/

CREATE OR REPLACE TRIGGER trg_fare_attributes_rule
BEFORE INSERT OR UPDATE OR DELETE ON fare_attributes
BEGIN
    prc_enforce_change_rule('FARE_ATTRIBUTES', CASE WHEN INSERTING THEN 'INSERT' WHEN UPDATING THEN 'UPDATE' ELSE 'DELETE' END);
END trg_fare_attributes_rule;
/

CREATE OR REPLACE TRIGGER trg_revenue_alerts_rule
BEFORE INSERT OR UPDATE OR DELETE ON revenue_alerts
BEGIN
    prc_enforce_change_rule('REVENUE_ALERTS', CASE WHEN INSERTING THEN 'INSERT' WHEN UPDATING THEN 'UPDATE' ELSE 'DELETE' END);
END trg_revenue_alerts_rule;
/

-- row-level business guard (kept from the original design): no fares on a bus that is not in service or on a closed day
CREATE OR REPLACE TRIGGER trg_fare_txn_guard
BEFORE INSERT OR UPDATE ON fare_transactions
FOR EACH ROW
DECLARE
    v_vehicle trip_runs.vehicle_id%TYPE;
    v_route   routes.route_id%TYPE;
    v_date    trip_runs.run_date%TYPE;
    v_closed  NUMBER;
BEGIN
    SELECT tr.vehicle_id, t.route_id, tr.run_date INTO v_vehicle, v_route, v_date
      FROM trip_runs tr JOIN trips t ON t.trip_id = tr.trip_id WHERE tr.run_id = :NEW.run_id;

    IF fn_is_vehicle_in_service(v_vehicle) = 'N' THEN
        pkg_bft_audit.log_event('FARE_TRANSACTIONS', 'GUARD', TO_CHAR(:NEW.run_id), pkg_bft_audit.c_denied, 'Vehicle ' || v_vehicle || ' not in service');
        RAISE_APPLICATION_ERROR(-20002, 'Fare refused: vehicle ' || v_vehicle || ' is not IN_SERVICE.');
    END IF;
    SELECT COUNT(*) INTO v_closed FROM daily_revenue
     WHERE revenue_date = v_date AND route_id = v_route AND vehicle_id = v_vehicle AND is_closed = 'Y';
    IF v_closed > 0 THEN
        pkg_bft_audit.log_event('FARE_TRANSACTIONS', 'GUARD', TO_CHAR(:NEW.run_id), pkg_bft_audit.c_denied, 'Day closed ' || TO_CHAR(v_date, 'YYYY-MM-DD'));
        RAISE_APPLICATION_ERROR(-20003, 'Fare refused: ' || TO_CHAR(v_date, 'YYYY-MM-DD') || ' is already closed for this bus and route.');
    END IF;
EXCEPTION
    WHEN NO_DATA_FOUND THEN NULL;        -- unknown run: the foreign key reports it with the standard Oracle error
END trg_fare_txn_guard;
/
SHOW ERRORS
