/* =============================================================================
   Name:         Uwimana Aline
   Student ID:   20251SEN260
   Group:        B
   Project:      busFareTrack (Public Bus Trip and Fare/Revenue Monitor)
   PDB / Schema: b_20251sen260_aline_bft_db / ALINE_ADMIN
   Script:       database/ddl/01_create_tables.sql
   Purpose:      Task 3: create all tables in BFT_DATA, parents before children; every NOT NULL is named (nn_<table>_<column>).
   ============================================================================= */

SET ECHO ON
SET SERVEROUTPUT ON

SELECT SYS_CONTEXT('USERENV','CON_NAME') AS pdb, SYS_CONTEXT('USERENV','SESSION_USER') AS db_user, SYSTIMESTAMP AS run_at FROM dual;

-- Bus operators licensed in Kigali (KBS, RFTC, Royal Express) - one row per operator from agency.txt.
CREATE TABLE agency (
    agency_id             NUMBER(3) CONSTRAINT nn_agency_agency_id NOT NULL,
    agency_name           VARCHAR2(60) CONSTRAINT nn_agency_agency_name NOT NULL,
    agency_url            VARCHAR2(200),
    agency_timezone       VARCHAR2(40) DEFAULT 'Africa/Kigali' CONSTRAINT nn_agency_agency_timezone NOT NULL
) TABLESPACE bft_data;

-- Service patterns (weekday vs weekend) that trips follow, from calendar.txt.
CREATE TABLE calendar (
    service_id            NUMBER(2) CONSTRAINT nn_calendar_service_id NOT NULL,
    monday                NUMBER(1) CONSTRAINT nn_calendar_monday NOT NULL,
    tuesday               NUMBER(1) CONSTRAINT nn_calendar_tuesday NOT NULL,
    wednesday             NUMBER(1) CONSTRAINT nn_calendar_wednesday NOT NULL,
    thursday              NUMBER(1) CONSTRAINT nn_calendar_thursday NOT NULL,
    friday                NUMBER(1) CONSTRAINT nn_calendar_friday NOT NULL,
    saturday              NUMBER(1) CONSTRAINT nn_calendar_saturday NOT NULL,
    sunday                NUMBER(1) CONSTRAINT nn_calendar_sunday NOT NULL,
    start_date            DATE CONSTRAINT nn_calendar_start_date NOT NULL,
    end_date              DATE CONSTRAINT nn_calendar_end_date NOT NULL
) TABLESPACE bft_data;

-- Bus routes (e.g. 101 Remera-CBD) from routes.txt.
CREATE TABLE routes (
    route_id              NUMBER(5) CONSTRAINT nn_routes_route_id NOT NULL,
    agency_id             NUMBER(3) CONSTRAINT nn_routes_agency_id NOT NULL,
    route_short_name      VARCHAR2(10) CONSTRAINT nn_routes_route_short_name NOT NULL,
    route_long_name       VARCHAR2(100) CONSTRAINT nn_routes_route_long_name NOT NULL,
    route_type            NUMBER(2) DEFAULT 3 CONSTRAINT nn_routes_route_type NOT NULL,
    route_desc            VARCHAR2(200)
) TABLESPACE bft_data;

-- Physical bus stops with coordinates, from stops.txt (2,607 rows).
CREATE TABLE stops (
    stop_id               NUMBER(10) CONSTRAINT nn_stops_stop_id NOT NULL,
    stop_name             VARCHAR2(100) CONSTRAINT nn_stops_stop_name NOT NULL,
    is_named              CHAR(1) DEFAULT 'Y' CONSTRAINT nn_stops_is_named NOT NULL,
    stop_lat              NUMBER(9,6) CONSTRAINT nn_stops_stop_lat NOT NULL,
    stop_lon              NUMBER(9,6) CONSTRAINT nn_stops_stop_lon NOT NULL
) TABLESPACE bft_data;

-- Fare tiers (price, currency, payment rules) from fare_attributes.txt (49 rows).
CREATE TABLE fare_attributes (
    fare_id               NUMBER(5) CONSTRAINT nn_fare_attributes_fare_id NOT NULL,
    price                 NUMBER(8,2) CONSTRAINT nn_fare_attributes_price NOT NULL,
    currency_type         CHAR(3) DEFAULT 'RWF' CONSTRAINT nn_fare_attributes_currency_type NOT NULL,
    payment_method        NUMBER(1) CONSTRAINT nn_fare_attributes_payment_method NOT NULL,
    transfers             NUMBER(1) CONSTRAINT nn_fare_attributes_transfers NOT NULL,
    agency_id             NUMBER(3) CONSTRAINT nn_fare_attributes_agency_id NOT NULL
) TABLESPACE bft_data;

-- Junction table: which fare applies to which route (many-to-many), from fare_rules.txt.
CREATE TABLE fare_rules (
    fare_id               NUMBER(5) CONSTRAINT nn_fare_rules_fare_id NOT NULL,
    route_id              NUMBER(5) CONSTRAINT nn_fare_rules_route_id NOT NULL
) TABLESPACE bft_data;

-- Scheduled journeys on a route (timetable level), from trips.txt (220 rows).
CREATE TABLE trips (
    trip_id               NUMBER(10) CONSTRAINT nn_trips_trip_id NOT NULL,
    route_id              NUMBER(5) CONSTRAINT nn_trips_route_id NOT NULL,
    service_id            NUMBER(2) CONSTRAINT nn_trips_service_id NOT NULL,
    direction_id          NUMBER(1) CONSTRAINT nn_trips_direction_id NOT NULL,
    shape_id              NUMBER(10)
) TABLESPACE bft_data;

-- Ordered stops of each trip with scheduled times, from stop_times.txt (2,608 rows).
CREATE TABLE stop_times (
    trip_id               NUMBER(10) CONSTRAINT nn_stop_times_trip_id NOT NULL,
    stop_sequence         NUMBER(3) CONSTRAINT nn_stop_times_stop_sequence NOT NULL,
    stop_id               NUMBER(10) CONSTRAINT nn_stop_times_stop_id NOT NULL,
    arrival_time          VARCHAR2(8) CONSTRAINT nn_stop_times_arrival_time NOT NULL,
    departure_time        VARCHAR2(8) CONSTRAINT nn_stop_times_departure_time NOT NULL
) TABLESPACE bft_data;

-- How often a trip departs within a time window (headway), from frequencies.txt (220 rows).
CREATE TABLE frequencies (
    trip_id               NUMBER(10) CONSTRAINT nn_frequencies_trip_id NOT NULL,
    start_time            VARCHAR2(8) CONSTRAINT nn_frequencies_start_time NOT NULL,
    end_time              VARCHAR2(8) CONSTRAINT nn_frequencies_end_time NOT NULL,
    headway_secs          NUMBER(5) CONSTRAINT nn_frequencies_headway_secs NOT NULL
) TABLESPACE bft_data;

-- Buses owned by operators (SIMULATED - not in the GTFS feed).
CREATE TABLE vehicles (
    vehicle_id            NUMBER(6) GENERATED BY DEFAULT AS IDENTITY CONSTRAINT nn_vehicles_vehicle_id NOT NULL,
    agency_id             NUMBER(3) CONSTRAINT nn_vehicles_agency_id NOT NULL,
    plate_number          VARCHAR2(12) CONSTRAINT nn_vehicles_plate_number NOT NULL,
    capacity              NUMBER(3) DEFAULT 30 CONSTRAINT nn_vehicles_capacity NOT NULL,
    status                VARCHAR2(15) DEFAULT 'IN_SERVICE' CONSTRAINT nn_vehicles_status NOT NULL,
    created_at            TIMESTAMP DEFAULT SYSTIMESTAMP CONSTRAINT nn_vehicles_created_at NOT NULL
) TABLESPACE bft_data;

-- One real execution of a scheduled trip on one date by one bus (SIMULATED). Bridge between timetable and money.
CREATE TABLE trip_runs (
    run_id                NUMBER(10) GENERATED BY DEFAULT AS IDENTITY CONSTRAINT nn_trip_runs_run_id NOT NULL,
    trip_id               NUMBER(10) CONSTRAINT nn_trip_runs_trip_id NOT NULL,
    vehicle_id            NUMBER(6) CONSTRAINT nn_trip_runs_vehicle_id NOT NULL,
    run_date              DATE CONSTRAINT nn_trip_runs_run_date NOT NULL,
    run_status            VARCHAR2(12) DEFAULT 'SCHEDULED' CONSTRAINT nn_trip_runs_run_status NOT NULL,
    expected_revenue_rwf  NUMBER(10,2) DEFAULT 0 CONSTRAINT nn_trip_runs_expected_revenue_rwf NOT NULL
) TABLESPACE bft_data;

-- One smart-card fare validation on a trip run (SIMULATED; card ids are hashed).
CREATE TABLE fare_transactions (
    txn_id                NUMBER(12) GENERATED BY DEFAULT AS IDENTITY CONSTRAINT nn_fare_transactions_txn_id NOT NULL,
    run_id                NUMBER(10) CONSTRAINT nn_fare_transactions_run_id NOT NULL,
    fare_id               NUMBER(5) CONSTRAINT nn_fare_transactions_fare_id NOT NULL,
    card_hash             VARCHAR2(64) CONSTRAINT nn_fare_transactions_card_hash NOT NULL,
    validation_time       TIMESTAMP(0) CONSTRAINT nn_fare_transactions_validation_time NOT NULL,
    amount_rwf            NUMBER(8,2) CONSTRAINT nn_fare_transactions_amount_rwf NOT NULL,
    payment_channel       VARCHAR2(15) DEFAULT 'TAP_AND_GO' CONSTRAINT nn_fare_transactions_payment_channel NOT NULL,
    txn_status            VARCHAR2(10) DEFAULT 'VALID' CONSTRAINT nn_fare_transactions_txn_status NOT NULL
) TABLESPACE bft_data;

-- Closed totals per day, route and bus, written by close_day.
CREATE TABLE daily_revenue (
    revenue_id            NUMBER(10) GENERATED BY DEFAULT AS IDENTITY CONSTRAINT nn_daily_revenue_revenue_id NOT NULL,
    revenue_date          DATE CONSTRAINT nn_daily_revenue_revenue_date NOT NULL,
    route_id              NUMBER(5) CONSTRAINT nn_daily_revenue_route_id NOT NULL,
    vehicle_id            NUMBER(6) CONSTRAINT nn_daily_revenue_vehicle_id NOT NULL,
    trip_count            NUMBER(5) DEFAULT 0 CONSTRAINT nn_daily_revenue_trip_count NOT NULL,
    validation_count      NUMBER(7) DEFAULT 0 CONSTRAINT nn_daily_revenue_validation_count NOT NULL,
    expected_revenue_rwf  NUMBER(12,2) DEFAULT 0 CONSTRAINT nn_daily_revenue_expected_revenue_rwf NOT NULL,
    actual_revenue_rwf    NUMBER(12,2) DEFAULT 0 CONSTRAINT nn_daily_revenue_actual_revenue_rwf NOT NULL,
    variance_rwf          NUMBER(12,2) DEFAULT 0 CONSTRAINT nn_daily_revenue_variance_rwf NOT NULL,
    is_closed             CHAR(1) DEFAULT 'N' CONSTRAINT nn_daily_revenue_is_closed NOT NULL,
    closed_at             TIMESTAMP
) TABLESPACE bft_data;

-- Flags raised when actual revenue is below expected.
CREATE TABLE revenue_alerts (
    alert_id              NUMBER(10) GENERATED BY DEFAULT AS IDENTITY CONSTRAINT nn_revenue_alerts_alert_id NOT NULL,
    alert_date            DATE CONSTRAINT nn_revenue_alerts_alert_date NOT NULL,
    route_id              NUMBER(5) CONSTRAINT nn_revenue_alerts_route_id NOT NULL,
    vehicle_id            NUMBER(6) CONSTRAINT nn_revenue_alerts_vehicle_id NOT NULL,
    run_id                NUMBER(10),
    expected_revenue_rwf  NUMBER(12,2) CONSTRAINT nn_revenue_alerts_expected_revenue_rwf NOT NULL,
    actual_revenue_rwf    NUMBER(12,2) CONSTRAINT nn_revenue_alerts_actual_revenue_rwf NOT NULL,
    shortfall_rwf         NUMBER(12,2) CONSTRAINT nn_revenue_alerts_shortfall_rwf NOT NULL,
    severity              VARCHAR2(10) DEFAULT 'MEDIUM' CONSTRAINT nn_revenue_alerts_severity NOT NULL,
    alert_status          VARCHAR2(15) DEFAULT 'OPEN' CONSTRAINT nn_revenue_alerts_alert_status NOT NULL,
    notes                 VARCHAR2(255),
    created_at            TIMESTAMP DEFAULT SYSTIMESTAMP CONSTRAINT nn_revenue_alerts_created_at NOT NULL
) TABLESPACE bft_data;

-- Who tried what, when, and whether it was ALLOWED or DENIED (never updated).
CREATE TABLE audit_log (
    audit_id              NUMBER(12) GENERATED BY DEFAULT AS IDENTITY CONSTRAINT nn_audit_log_audit_id NOT NULL,
    event_time            TIMESTAMP DEFAULT SYSTIMESTAMP CONSTRAINT nn_audit_log_event_time NOT NULL,
    db_user               VARCHAR2(60) DEFAULT SYS_CONTEXT('USERENV','SESSION_USER') CONSTRAINT nn_audit_log_db_user NOT NULL,
    object_name           VARCHAR2(40) CONSTRAINT nn_audit_log_object_name NOT NULL,
    action_type           VARCHAR2(20) CONSTRAINT nn_audit_log_action_type NOT NULL,
    target_key            VARCHAR2(80),
    result                VARCHAR2(7) CONSTRAINT nn_audit_log_result NOT NULL,
    detail_message        VARCHAR2(255)
) TABLESPACE bft_data;

-- Public holidays that block data changes (Phase VI).
CREATE TABLE holidays (
    holiday_id            NUMBER(6) GENERATED BY DEFAULT AS IDENTITY CONSTRAINT nn_holidays_holiday_id NOT NULL,
    holiday_date          DATE CONSTRAINT nn_holidays_holiday_date NOT NULL,
    holiday_name          VARCHAR2(80) CONSTRAINT nn_holidays_holiday_name NOT NULL
) TABLESPACE bft_data;

-- Business parameters kept out of the code (fare cap, alert thresholds, test mode).
CREATE TABLE settings (
    setting_key           VARCHAR2(40) CONSTRAINT nn_settings_setting_key NOT NULL,
    setting_value         VARCHAR2(100) CONSTRAINT nn_settings_setting_value NOT NULL,
    description           VARCHAR2(200)
) TABLESPACE bft_data;

SELECT table_name, tablespace_name FROM user_tables WHERE table_name IN ('AGENCY','CALENDAR','ROUTES','STOPS','FARE_ATTRIBUTES','FARE_RULES','TRIPS','STOP_TIMES','FREQUENCIES','VEHICLES','TRIP_RUNS','FARE_TRANSACTIONS','DAILY_REVENUE','REVENUE_ALERTS','AUDIT_LOG','HOLIDAYS','SETTINGS') ORDER BY table_name;
