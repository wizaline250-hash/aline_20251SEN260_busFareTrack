/* =============================================================================
   Name:         Uwimana Aline
   Student ID:   20251SEN260
   Group:        B
   Project:      busFareTrack (Public Bus Trip and Fare/Revenue Monitor)
   PDB / Schema: b_20251sen260_aline_bft_db / ALINE_ADMIN
   Script:       database/ddl/03_indexes.sql
   Purpose:      Task 5: index every foreign key, plus composite and function-based indexes, all in BFT_IDX.
   ============================================================================= */

SET ECHO ON

CREATE INDEX idx_routes_agency_id ON routes (agency_id) TABLESPACE bft_idx;  -- FK index (joins route -> agency, parent delete check)
CREATE INDEX idx_stops_name_upper ON stops (UPPER(stop_name)) TABLESPACE bft_idx;  -- Function-based: case-insensitive stop search
CREATE INDEX idx_fare_attributes_agency_id ON fare_attributes (agency_id) TABLESPACE bft_idx;  -- FK index
CREATE INDEX idx_fare_rules_route_id ON fare_rules (route_id) TABLESPACE bft_idx;  -- FK index (PK already covers fare_id as leading column)
CREATE INDEX idx_trips_route_id ON trips (route_id) TABLESPACE bft_idx;  -- FK index
CREATE INDEX idx_trips_service_id ON trips (service_id) TABLESPACE bft_idx;  -- FK index
CREATE INDEX idx_stop_times_stop_id ON stop_times (stop_id) TABLESPACE bft_idx;  -- FK index; also speeds "which trips use this stop"
CREATE INDEX idx_vehicles_agency_id ON vehicles (agency_id) TABLESPACE bft_idx;  -- FK index
CREATE INDEX idx_trip_runs_vehicle_id ON trip_runs (vehicle_id) TABLESPACE bft_idx;  -- FK index
CREATE INDEX idx_trip_runs_date_status ON trip_runs (run_date, run_status) TABLESPACE bft_idx;  -- Composite: daily reports filter by date then status
CREATE INDEX idx_fare_transactions_fare_id ON fare_transactions (fare_id) TABLESPACE bft_idx;  -- FK index (run_id is covered by the unique index uq_fare_transactions_tap)
CREATE INDEX idx_fare_transactions_time ON fare_transactions (validation_time) TABLESPACE bft_idx;  -- Range filters by time of day / date
CREATE INDEX idx_daily_revenue_route_id ON daily_revenue (route_id) TABLESPACE bft_idx;  -- FK index
CREATE INDEX idx_daily_revenue_vehicle_id ON daily_revenue (vehicle_id) TABLESPACE bft_idx;  -- FK index
CREATE INDEX idx_revenue_alerts_route_id ON revenue_alerts (route_id) TABLESPACE bft_idx;  -- FK index
CREATE INDEX idx_revenue_alerts_vehicle_id ON revenue_alerts (vehicle_id) TABLESPACE bft_idx;  -- FK index
CREATE INDEX idx_revenue_alerts_run_id ON revenue_alerts (run_id) TABLESPACE bft_idx;  -- FK index (needed by ON DELETE SET NULL)
CREATE INDEX idx_revenue_alerts_status_date ON revenue_alerts (alert_status, alert_date) TABLESPACE bft_idx;  -- Composite: dashboard lists open alerts by date
CREATE INDEX idx_audit_log_user_time ON audit_log (db_user, event_time) TABLESPACE bft_idx;  -- Composite: "what did user X do today?"

-- Gather statistics so the optimizer sees the real row counts (run again after the data load)
BEGIN DBMS_STATS.GATHER_SCHEMA_STATS(ownname => USER, cascade => TRUE); END;
/

SELECT index_name, table_name, index_type, uniqueness, tablespace_name, status
FROM   user_indexes
WHERE  table_name IN ('AGENCY','CALENDAR','ROUTES','STOPS','FARE_ATTRIBUTES','FARE_RULES','TRIPS','STOP_TIMES','FREQUENCIES','VEHICLES','TRIP_RUNS','FARE_TRANSACTIONS','DAILY_REVENUE','REVENUE_ALERTS','AUDIT_LOG','HOLIDAYS','SETTINGS')
ORDER  BY table_name, index_name;

-- FK columns that are NOT the leading column of any index (must return 0 rows)
SELECT cc.table_name, cc.constraint_name, cc.column_name
FROM   user_cons_columns cc JOIN user_constraints c ON c.constraint_name = cc.constraint_name
WHERE  c.constraint_type = 'R' AND cc.position = 1
AND    NOT EXISTS (SELECT 1 FROM user_ind_columns ic
                   WHERE ic.table_name = cc.table_name AND ic.column_name = cc.column_name AND ic.column_position = 1);
