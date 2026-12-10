-- =============================================================================
-- File:    database/ddl/02_constraints.sql
-- Purpose: Named constraints with indexes in BFT_IDX
-- =============================================================================

ALTER TABLE operators ADD CONSTRAINT pk_operators PRIMARY KEY (operator_id) USING INDEX TABLESPACE bft_idx;
ALTER TABLE routes ADD CONSTRAINT pk_routes PRIMARY KEY (route_id) USING INDEX TABLESPACE bft_idx;
ALTER TABLE vehicles ADD CONSTRAINT pk_vehicles PRIMARY KEY (vehicle_id) USING INDEX TABLESPACE bft_idx;
ALTER TABLE trips ADD CONSTRAINT pk_trips PRIMARY KEY (trip_id) USING INDEX TABLESPACE bft_idx;
ALTER TABLE fare_transactions ADD CONSTRAINT pk_fare_transactions PRIMARY KEY (txn_id) USING INDEX TABLESPACE bft_idx;
ALTER TABLE daily_revenue ADD CONSTRAINT pk_daily_revenue PRIMARY KEY (revenue_id) USING INDEX TABLESPACE bft_idx;
ALTER TABLE revenue_alerts ADD CONSTRAINT pk_revenue_alerts PRIMARY KEY (alert_id) USING INDEX TABLESPACE bft_idx;
ALTER TABLE audit_log ADD CONSTRAINT pk_audit_log PRIMARY KEY (audit_id) USING INDEX TABLESPACE bft_idx;

ALTER TABLE operators ADD CONSTRAINT uq_operators_name UNIQUE (operator_name) USING INDEX TABLESPACE bft_idx;
ALTER TABLE routes ADD CONSTRAINT uq_routes_op_code_dir UNIQUE (operator_id, route_code, direction) USING INDEX TABLESPACE bft_idx;
ALTER TABLE vehicles ADD CONSTRAINT uq_vehicles_plate UNIQUE (plate_number) USING INDEX TABLESPACE bft_idx;
ALTER TABLE daily_revenue ADD CONSTRAINT uq_daily_rev_day_rt_veh UNIQUE (revenue_date, route_id, vehicle_id) USING INDEX TABLESPACE bft_idx;

ALTER TABLE routes ADD CONSTRAINT fk_routes_operator FOREIGN KEY (operator_id) REFERENCES operators (operator_id);
ALTER TABLE vehicles ADD CONSTRAINT fk_vehicles_operator FOREIGN KEY (operator_id) REFERENCES operators (operator_id);
ALTER TABLE trips ADD CONSTRAINT fk_trips_route FOREIGN KEY (route_id) REFERENCES routes (route_id);
ALTER TABLE trips ADD CONSTRAINT fk_trips_vehicle FOREIGN KEY (vehicle_id) REFERENCES vehicles (vehicle_id);
ALTER TABLE fare_transactions ADD CONSTRAINT fk_fare_txn_trip FOREIGN KEY (trip_id) REFERENCES trips (trip_id);
ALTER TABLE daily_revenue ADD CONSTRAINT fk_daily_rev_route FOREIGN KEY (route_id) REFERENCES routes (route_id);
ALTER TABLE daily_revenue ADD CONSTRAINT fk_daily_rev_vehicle FOREIGN KEY (vehicle_id) REFERENCES vehicles (vehicle_id);
ALTER TABLE revenue_alerts ADD CONSTRAINT fk_rev_alerts_route FOREIGN KEY (route_id) REFERENCES routes (route_id);
ALTER TABLE revenue_alerts ADD CONSTRAINT fk_rev_alerts_vehicle FOREIGN KEY (vehicle_id) REFERENCES vehicles (vehicle_id);
ALTER TABLE revenue_alerts ADD CONSTRAINT fk_rev_alerts_trip FOREIGN KEY (trip_id) REFERENCES trips (trip_id) ON DELETE SET NULL;

ALTER TABLE operators ADD CONSTRAINT ck_operators_active CHECK (is_active IN ('Y', 'N'));
ALTER TABLE routes ADD CONSTRAINT ck_routes_dir CHECK (direction IN ('OUTBOUND', 'INBOUND'));
ALTER TABLE routes ADD CONSTRAINT ck_routes_base_fare CHECK (base_fare_rwf > 0);
ALTER TABLE vehicles ADD CONSTRAINT ck_vehicles_cap CHECK (capacity > 0);
ALTER TABLE vehicles ADD CONSTRAINT ck_vehicles_status CHECK (status IN ('IN_SERVICE', 'MAINTENANCE', 'OUT_OF_SERVICE'));
ALTER TABLE trips ADD CONSTRAINT ck_trips_exp_fare CHECK (expected_fare_rwf >= 0);
ALTER TABLE trips ADD CONSTRAINT ck_trips_status CHECK (trip_status IN ('SCHEDULED', 'ACTIVE', 'COMPLETED', 'CANCELLED'));
ALTER TABLE fare_transactions ADD CONSTRAINT ck_fare_txn_amt CHECK (fare_amount_rwf > 0);
ALTER TABLE fare_transactions ADD CONSTRAINT ck_fare_txn_chan CHECK (payment_channel IN ('TAP_AND_GO', 'MOBILE_MONEY', 'CASH', 'CARD'));
ALTER TABLE fare_transactions ADD CONSTRAINT ck_fare_txn_status CHECK (txn_status IN ('VALID', 'REVERSED', 'FLAGGED'));
ALTER TABLE daily_revenue ADD CONSTRAINT ck_daily_rev_closed CHECK (is_closed IN ('Y', 'N'));
ALTER TABLE revenue_alerts ADD CONSTRAINT ck_rev_alerts_sev CHECK (severity IN ('LOW', 'MEDIUM', 'HIGH'));
ALTER TABLE revenue_alerts ADD CONSTRAINT ck_rev_alerts_status CHECK (alert_status IN ('OPEN', 'INVESTIGATING', 'RESOLVED'));
ALTER TABLE audit_log ADD CONSTRAINT ck_audit_allowed CHECK (was_allowed IN ('Y', 'N'));

SELECT table_name, constraint_name, constraint_type, status
FROM user_constraints
WHERE constraint_name NOT LIKE 'SYS_%'
ORDER BY table_name, constraint_type, constraint_name;
