/* =============================================================================
   Name:         Uwimana Aline
   Student ID:   20251SEN260
   Group:        B
   Project:      busFareTrack (Public Bus Trip and Fare/Revenue Monitor)
   PDB / Schema: b_20251sen260_aline_bft_db / ALINE_ADMIN
   Script:       database/ddl/02_constraints.sql
   Purpose:      Task 3/4: named PK, UNIQUE, FOREIGN KEY (with delete rules) and CHECK constraints, all ENABLE VALIDATE.
   ============================================================================= */

SET ECHO ON

-- ===== PRIMARY KEYS (index stored in BFT_IDX) =====

ALTER TABLE agency ADD CONSTRAINT pk_agency PRIMARY KEY (agency_id) USING INDEX TABLESPACE bft_idx ENABLE VALIDATE;
ALTER TABLE calendar ADD CONSTRAINT pk_calendar PRIMARY KEY (service_id) USING INDEX TABLESPACE bft_idx ENABLE VALIDATE;
ALTER TABLE routes ADD CONSTRAINT pk_routes PRIMARY KEY (route_id) USING INDEX TABLESPACE bft_idx ENABLE VALIDATE;
ALTER TABLE stops ADD CONSTRAINT pk_stops PRIMARY KEY (stop_id) USING INDEX TABLESPACE bft_idx ENABLE VALIDATE;
ALTER TABLE fare_attributes ADD CONSTRAINT pk_fare_attributes PRIMARY KEY (fare_id) USING INDEX TABLESPACE bft_idx ENABLE VALIDATE;
ALTER TABLE fare_rules ADD CONSTRAINT pk_fare_rules PRIMARY KEY (fare_id, route_id) USING INDEX TABLESPACE bft_idx ENABLE VALIDATE;
ALTER TABLE trips ADD CONSTRAINT pk_trips PRIMARY KEY (trip_id) USING INDEX TABLESPACE bft_idx ENABLE VALIDATE;
ALTER TABLE stop_times ADD CONSTRAINT pk_stop_times PRIMARY KEY (trip_id, stop_sequence) USING INDEX TABLESPACE bft_idx ENABLE VALIDATE;
ALTER TABLE frequencies ADD CONSTRAINT pk_frequencies PRIMARY KEY (trip_id, start_time) USING INDEX TABLESPACE bft_idx ENABLE VALIDATE;
ALTER TABLE vehicles ADD CONSTRAINT pk_vehicles PRIMARY KEY (vehicle_id) USING INDEX TABLESPACE bft_idx ENABLE VALIDATE;
ALTER TABLE trip_runs ADD CONSTRAINT pk_trip_runs PRIMARY KEY (run_id) USING INDEX TABLESPACE bft_idx ENABLE VALIDATE;
ALTER TABLE fare_transactions ADD CONSTRAINT pk_fare_transactions PRIMARY KEY (txn_id) USING INDEX TABLESPACE bft_idx ENABLE VALIDATE;
ALTER TABLE daily_revenue ADD CONSTRAINT pk_daily_revenue PRIMARY KEY (revenue_id) USING INDEX TABLESPACE bft_idx ENABLE VALIDATE;
ALTER TABLE revenue_alerts ADD CONSTRAINT pk_revenue_alerts PRIMARY KEY (alert_id) USING INDEX TABLESPACE bft_idx ENABLE VALIDATE;
ALTER TABLE audit_log ADD CONSTRAINT pk_audit_log PRIMARY KEY (audit_id) USING INDEX TABLESPACE bft_idx ENABLE VALIDATE;
ALTER TABLE holidays ADD CONSTRAINT pk_holidays PRIMARY KEY (holiday_id) USING INDEX TABLESPACE bft_idx ENABLE VALIDATE;
ALTER TABLE settings ADD CONSTRAINT pk_settings PRIMARY KEY (setting_key) USING INDEX TABLESPACE bft_idx ENABLE VALIDATE;

-- ===== UNIQUE =====
ALTER TABLE agency ADD CONSTRAINT uq_agency_agency_name UNIQUE (agency_name) USING INDEX TABLESPACE bft_idx ENABLE VALIDATE;
ALTER TABLE routes ADD CONSTRAINT uq_routes_route_short_name UNIQUE (route_short_name) USING INDEX TABLESPACE bft_idx ENABLE VALIDATE;
ALTER TABLE vehicles ADD CONSTRAINT uq_vehicles_plate_number UNIQUE (plate_number) USING INDEX TABLESPACE bft_idx ENABLE VALIDATE;
ALTER TABLE trip_runs ADD CONSTRAINT uq_trip_runs_trip_date UNIQUE (trip_id, run_date) USING INDEX TABLESPACE bft_idx ENABLE VALIDATE;
ALTER TABLE fare_transactions ADD CONSTRAINT uq_fare_transactions_tap UNIQUE (run_id, card_hash, validation_time) USING INDEX TABLESPACE bft_idx ENABLE VALIDATE;
ALTER TABLE daily_revenue ADD CONSTRAINT uq_daily_revenue_day_route_vehicle UNIQUE (revenue_date, route_id, vehicle_id) USING INDEX TABLESPACE bft_idx ENABLE VALIDATE;
ALTER TABLE holidays ADD CONSTRAINT uq_holidays_holiday_date UNIQUE (holiday_date) USING INDEX TABLESPACE bft_idx ENABLE VALIDATE;

-- ===== FOREIGN KEYS (rule shown at the end of each line) =====
ALTER TABLE routes ADD CONSTRAINT fk_routes_agency FOREIGN KEY (agency_id) REFERENCES agency (agency_id) ENABLE VALIDATE;  -- NO ACTION
ALTER TABLE fare_attributes ADD CONSTRAINT fk_fare_attributes_agency FOREIGN KEY (agency_id) REFERENCES agency (agency_id) ENABLE VALIDATE;  -- NO ACTION
ALTER TABLE fare_rules ADD CONSTRAINT fk_fare_rules_fare_attributes FOREIGN KEY (fare_id) REFERENCES fare_attributes (fare_id) ON DELETE CASCADE ENABLE VALIDATE;  -- CASCADE
ALTER TABLE fare_rules ADD CONSTRAINT fk_fare_rules_routes FOREIGN KEY (route_id) REFERENCES routes (route_id) ON DELETE CASCADE ENABLE VALIDATE;  -- CASCADE
ALTER TABLE trips ADD CONSTRAINT fk_trips_routes FOREIGN KEY (route_id) REFERENCES routes (route_id) ENABLE VALIDATE;  -- NO ACTION
ALTER TABLE trips ADD CONSTRAINT fk_trips_calendar FOREIGN KEY (service_id) REFERENCES calendar (service_id) ENABLE VALIDATE;  -- NO ACTION
ALTER TABLE stop_times ADD CONSTRAINT fk_stop_times_trips FOREIGN KEY (trip_id) REFERENCES trips (trip_id) ON DELETE CASCADE ENABLE VALIDATE;  -- CASCADE
ALTER TABLE stop_times ADD CONSTRAINT fk_stop_times_stops FOREIGN KEY (stop_id) REFERENCES stops (stop_id) ENABLE VALIDATE;  -- NO ACTION
ALTER TABLE frequencies ADD CONSTRAINT fk_frequencies_trips FOREIGN KEY (trip_id) REFERENCES trips (trip_id) ON DELETE CASCADE ENABLE VALIDATE;  -- CASCADE
ALTER TABLE vehicles ADD CONSTRAINT fk_vehicles_agency FOREIGN KEY (agency_id) REFERENCES agency (agency_id) ENABLE VALIDATE;  -- NO ACTION
ALTER TABLE trip_runs ADD CONSTRAINT fk_trip_runs_trips FOREIGN KEY (trip_id) REFERENCES trips (trip_id) ENABLE VALIDATE;  -- NO ACTION
ALTER TABLE trip_runs ADD CONSTRAINT fk_trip_runs_vehicles FOREIGN KEY (vehicle_id) REFERENCES vehicles (vehicle_id) ENABLE VALIDATE;  -- NO ACTION
ALTER TABLE fare_transactions ADD CONSTRAINT fk_fare_transactions_trip_runs FOREIGN KEY (run_id) REFERENCES trip_runs (run_id) ENABLE VALIDATE;  -- NO ACTION
ALTER TABLE fare_transactions ADD CONSTRAINT fk_fare_transactions_fare_attributes FOREIGN KEY (fare_id) REFERENCES fare_attributes (fare_id) ENABLE VALIDATE;  -- NO ACTION
ALTER TABLE daily_revenue ADD CONSTRAINT fk_daily_revenue_routes FOREIGN KEY (route_id) REFERENCES routes (route_id) ENABLE VALIDATE;  -- NO ACTION
ALTER TABLE daily_revenue ADD CONSTRAINT fk_daily_revenue_vehicles FOREIGN KEY (vehicle_id) REFERENCES vehicles (vehicle_id) ENABLE VALIDATE;  -- NO ACTION
ALTER TABLE revenue_alerts ADD CONSTRAINT fk_revenue_alerts_routes FOREIGN KEY (route_id) REFERENCES routes (route_id) ENABLE VALIDATE;  -- NO ACTION
ALTER TABLE revenue_alerts ADD CONSTRAINT fk_revenue_alerts_vehicles FOREIGN KEY (vehicle_id) REFERENCES vehicles (vehicle_id) ENABLE VALIDATE;  -- NO ACTION
ALTER TABLE revenue_alerts ADD CONSTRAINT fk_revenue_alerts_trip_runs FOREIGN KEY (run_id) REFERENCES trip_runs (run_id) ON DELETE SET NULL ENABLE VALIDATE;  -- SET NULL

-- ===== CHECK =====
ALTER TABLE calendar ADD CONSTRAINT ck_calendar_days CHECK (monday IN (0,1) AND tuesday IN (0,1) AND wednesday IN (0,1) AND thursday IN (0,1) AND friday IN (0,1) AND saturday IN (0,1) AND sunday IN (0,1)) ENABLE VALIDATE;
ALTER TABLE calendar ADD CONSTRAINT ck_calendar_end_date CHECK (end_date >= start_date) ENABLE VALIDATE;
ALTER TABLE routes ADD CONSTRAINT ck_routes_route_type CHECK (route_type IN (3)) ENABLE VALIDATE;
ALTER TABLE stops ADD CONSTRAINT ck_stops_is_named CHECK (is_named IN ('Y','N')) ENABLE VALIDATE;
ALTER TABLE stops ADD CONSTRAINT ck_stops_stop_lat CHECK (stop_lat BETWEEN -2.10 AND -1.80) ENABLE VALIDATE;
ALTER TABLE stops ADD CONSTRAINT ck_stops_stop_lon CHECK (stop_lon BETWEEN 29.90 AND 30.30) ENABLE VALIDATE;
ALTER TABLE fare_attributes ADD CONSTRAINT ck_fare_attributes_price CHECK (price > 0) ENABLE VALIDATE;
ALTER TABLE fare_attributes ADD CONSTRAINT ck_fare_attributes_currency_type CHECK (currency_type = 'RWF') ENABLE VALIDATE;
ALTER TABLE fare_attributes ADD CONSTRAINT ck_fare_attributes_payment_method CHECK (payment_method IN (0,1)) ENABLE VALIDATE;
ALTER TABLE fare_attributes ADD CONSTRAINT ck_fare_attributes_transfers CHECK (transfers IN (0,1,2)) ENABLE VALIDATE;
ALTER TABLE trips ADD CONSTRAINT ck_trips_direction_id CHECK (direction_id IN (0,1)) ENABLE VALIDATE;
ALTER TABLE stop_times ADD CONSTRAINT ck_stop_times_stop_sequence CHECK (stop_sequence > 0) ENABLE VALIDATE;
ALTER TABLE stop_times ADD CONSTRAINT ck_stop_times_arrival_time CHECK (REGEXP_LIKE(arrival_time, '^[0-9]{2}:[0-5][0-9]:[0-5][0-9]$')) ENABLE VALIDATE;
ALTER TABLE stop_times ADD CONSTRAINT ck_stop_times_departure_time CHECK (REGEXP_LIKE(departure_time, '^[0-9]{2}:[0-5][0-9]:[0-5][0-9]$') AND departure_time >= arrival_time) ENABLE VALIDATE;
ALTER TABLE frequencies ADD CONSTRAINT ck_frequencies_headway_secs CHECK (headway_secs > 0) ENABLE VALIDATE;
ALTER TABLE frequencies ADD CONSTRAINT ck_frequencies_end_time CHECK (end_time > start_time) ENABLE VALIDATE;
ALTER TABLE vehicles ADD CONSTRAINT ck_vehicles_capacity CHECK (capacity > 0) ENABLE VALIDATE;
ALTER TABLE vehicles ADD CONSTRAINT ck_vehicles_status CHECK (status IN ('IN_SERVICE','MAINTENANCE','OUT_OF_SERVICE')) ENABLE VALIDATE;
ALTER TABLE trip_runs ADD CONSTRAINT ck_trip_runs_run_status CHECK (run_status IN ('SCHEDULED','ACTIVE','COMPLETED','CANCELLED')) ENABLE VALIDATE;
ALTER TABLE trip_runs ADD CONSTRAINT ck_trip_runs_expected_revenue_rwf CHECK (expected_revenue_rwf >= 0) ENABLE VALIDATE;
ALTER TABLE fare_transactions ADD CONSTRAINT ck_fare_transactions_amount_rwf CHECK (amount_rwf > 0) ENABLE VALIDATE;
ALTER TABLE fare_transactions ADD CONSTRAINT ck_fare_transactions_payment_channel CHECK (payment_channel IN ('TAP_AND_GO','MOBILE_MONEY','CASH','CARD')) ENABLE VALIDATE;
ALTER TABLE fare_transactions ADD CONSTRAINT ck_fare_transactions_txn_status CHECK (txn_status IN ('VALID','REVERSED','FLAGGED')) ENABLE VALIDATE;
ALTER TABLE daily_revenue ADD CONSTRAINT ck_daily_revenue_is_closed CHECK (is_closed IN ('Y','N')) ENABLE VALIDATE;
ALTER TABLE daily_revenue ADD CONSTRAINT ck_daily_revenue_closed_at CHECK ((is_closed = 'Y' AND closed_at IS NOT NULL) OR is_closed = 'N') ENABLE VALIDATE;
ALTER TABLE daily_revenue ADD CONSTRAINT ck_daily_revenue_trip_count CHECK (trip_count >= 0 AND validation_count >= 0) ENABLE VALIDATE;
ALTER TABLE revenue_alerts ADD CONSTRAINT ck_revenue_alerts_shortfall_rwf CHECK (shortfall_rwf > 0) ENABLE VALIDATE;
ALTER TABLE revenue_alerts ADD CONSTRAINT ck_revenue_alerts_severity CHECK (severity IN ('LOW','MEDIUM','HIGH')) ENABLE VALIDATE;
ALTER TABLE revenue_alerts ADD CONSTRAINT ck_revenue_alerts_alert_status CHECK (alert_status IN ('OPEN','INVESTIGATING','RESOLVED')) ENABLE VALIDATE;
ALTER TABLE audit_log ADD CONSTRAINT ck_audit_log_result CHECK (result IN ('ALLOWED','DENIED')) ENABLE VALIDATE;
ALTER TABLE holidays ADD CONSTRAINT ck_holidays_holiday_date CHECK (holiday_date = TRUNC(holiday_date)) ENABLE VALIDATE;

-- ===== PROOF: status of every constraint (name, type, table, status, validated) =====
COLUMN constraint_name FORMAT A40
COLUMN table_name FORMAT A20
SELECT constraint_name, constraint_type, table_name, status, validated
FROM   user_constraints
WHERE  table_name IN ('AGENCY','CALENDAR','ROUTES','STOPS','FARE_ATTRIBUTES','FARE_RULES','TRIPS','STOP_TIMES','FREQUENCIES','VEHICLES','TRIP_RUNS','FARE_TRANSACTIONS','DAILY_REVENUE','REVENUE_ALERTS','AUDIT_LOG','HOLIDAYS','SETTINGS')
ORDER  BY table_name, constraint_type, constraint_name;

-- must return 0 rows: no SYS_C names and nothing disabled/unvalidated
SELECT constraint_name, table_name, status, validated FROM user_constraints
WHERE  table_name IN ('AGENCY','CALENDAR','ROUTES','STOPS','FARE_ATTRIBUTES','FARE_RULES','TRIPS','STOP_TIMES','FREQUENCIES','VEHICLES','TRIP_RUNS','FARE_TRANSACTIONS','DAILY_REVENUE','REVENUE_ALERTS','AUDIT_LOG','HOLIDAYS','SETTINGS')
AND   (constraint_name LIKE 'SYS\_C%' ESCAPE '\' OR status <> 'ENABLED' OR validated <> 'VALIDATED');
