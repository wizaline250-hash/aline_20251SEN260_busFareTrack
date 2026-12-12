/* =============================================================================
   Name:         Uwimana Aline
   Student ID:   20251SEN260
   Group:        B
   Project:      busFareTrack (Public Bus Trip and Fare/Revenue Monitor)
   PDB / Schema: b_20251sen260_aline_bft_db / ALINE_ADMIN
   Script:       database/dml/05_staging_load.sql
   Purpose:      Task 7: create text-only staging tables, cleaning log and reject table; raw files are loaded with SQL*Loader (data/ctl/*.ctl).
   ============================================================================= */

SET ECHO ON
SET SERVEROUTPUT ON

/* HOW THE RAW DATA GETS IN (choose one):
   A) SQL*Loader (recommended): after this script, open a command prompt in data\ctl and run load_all.bat.
   B) SQL Developer: right-click each stg_ table > Import Data, pick the file, treat every column as text.
   Every staging column is VARCHAR2 so no row can be rejected for a data-type reason. */

CREATE TABLE cleaning_log (
    step_no        NUMBER(3)      CONSTRAINT nn_cleaning_log_step_no NOT NULL,
    table_name     VARCHAR2(30)   CONSTRAINT nn_cleaning_log_table_name NOT NULL,
    step_desc      VARCHAR2(200)  CONSTRAINT nn_cleaning_log_step_desc NOT NULL,
    rows_changed   NUMBER(8)      CONSTRAINT nn_cleaning_log_rows_changed NOT NULL,
    logged_at      TIMESTAMP DEFAULT SYSTIMESTAMP CONSTRAINT nn_cleaning_log_logged_at NOT NULL,
    CONSTRAINT pk_cleaning_log PRIMARY KEY (step_no) USING INDEX TABLESPACE bft_idx
) TABLESPACE bft_data;

CREATE TABLE stg_rejects (
    source_table   VARCHAR2(30)   CONSTRAINT nn_stg_rejects_source_table NOT NULL,
    reject_reason  VARCHAR2(200)  CONSTRAINT nn_stg_rejects_reject_reason NOT NULL,
    row_text       VARCHAR2(500)  CONSTRAINT nn_stg_rejects_row_text NOT NULL,
    rejected_at    TIMESTAMP DEFAULT SYSTIMESTAMP CONSTRAINT nn_stg_rejects_rejected_at NOT NULL
) TABLESPACE bft_data;

CREATE TABLE stg_agency (
    load_row      NUMBER,
    agency_id     VARCHAR2(500),
    agency_name   VARCHAR2(500),
    agency_url    VARCHAR2(500),
    agency_timezoneVARCHAR2(500)
) TABLESPACE bft_data;

CREATE TABLE stg_calendar (
    load_row      NUMBER,
    service_id    VARCHAR2(500),
    monday        VARCHAR2(500),
    tuesday       VARCHAR2(500),
    wednesday     VARCHAR2(500),
    thursday      VARCHAR2(500),
    friday        VARCHAR2(500),
    saturday      VARCHAR2(500),
    sunday        VARCHAR2(500),
    start_date    VARCHAR2(500),
    end_date      VARCHAR2(500)
) TABLESPACE bft_data;

CREATE TABLE stg_routes (
    load_row      NUMBER,
    route_id      VARCHAR2(500),
    agency_id     VARCHAR2(500),
    route_short_nameVARCHAR2(500),
    route_long_nameVARCHAR2(500),
    route_type    VARCHAR2(500),
    route_desc    VARCHAR2(500)
) TABLESPACE bft_data;

CREATE TABLE stg_stops (
    load_row      NUMBER,
    stop_id       VARCHAR2(500),
    stop_name     VARCHAR2(500),
    stop_lat      VARCHAR2(500),
    stop_lon      VARCHAR2(500),
    is_named      VARCHAR2(1)
) TABLESPACE bft_data;

CREATE TABLE stg_fare_attributes (
    load_row      NUMBER,
    fare_id       VARCHAR2(500),
    price         VARCHAR2(500),
    currency_type VARCHAR2(500),
    payment_methodVARCHAR2(500),
    transfers     VARCHAR2(500),
    agency_id     VARCHAR2(500)
) TABLESPACE bft_data;

CREATE TABLE stg_fare_rules (
    load_row      NUMBER,
    fare_id       VARCHAR2(500),
    route_id      VARCHAR2(500)
) TABLESPACE bft_data;

CREATE TABLE stg_trips (
    load_row      NUMBER,
    route_id      VARCHAR2(500),
    service_id    VARCHAR2(500),
    trip_id       VARCHAR2(500),
    direction_id  VARCHAR2(500),
    shape_id      VARCHAR2(500)
) TABLESPACE bft_data;

CREATE TABLE stg_stop_times (
    load_row      NUMBER,
    trip_id       VARCHAR2(500),
    arrival_time  VARCHAR2(500),
    departure_timeVARCHAR2(500),
    stop_id       VARCHAR2(500),
    stop_sequence VARCHAR2(500)
) TABLESPACE bft_data;

CREATE TABLE stg_frequencies (
    load_row      NUMBER,
    trip_id       VARCHAR2(500),
    start_time    VARCHAR2(500),
    end_time      VARCHAR2(500),
    headway_secs  VARCHAR2(500)
) TABLESPACE bft_data;

CREATE TABLE stg_vehicles (
    load_row      NUMBER,
    vehicle_id    VARCHAR2(500),
    agency_id     VARCHAR2(500),
    plate_number  VARCHAR2(500),
    capacity      VARCHAR2(500),
    status        VARCHAR2(500)
) TABLESPACE bft_data;

CREATE TABLE stg_trip_runs (
    load_row      NUMBER,
    run_id        VARCHAR2(500),
    trip_id       VARCHAR2(500),
    vehicle_id    VARCHAR2(500),
    run_date      VARCHAR2(500),
    run_status    VARCHAR2(500),
    expected_revenue_rwfVARCHAR2(500)
) TABLESPACE bft_data;

CREATE TABLE stg_fare_transactions (
    load_row      NUMBER,
    txn_id        VARCHAR2(500),
    run_id        VARCHAR2(500),
    fare_id       VARCHAR2(500),
    card_hash     VARCHAR2(500),
    validation_timeVARCHAR2(500),
    amount_rwf    VARCHAR2(500),
    payment_channelVARCHAR2(500),
    txn_status    VARCHAR2(500)
) TABLESPACE bft_data;

-- After running load_all.bat: raw row counts per staging table (compare with the files; header line excluded)
SELECT 'stg_agency' AS tbl, COUNT(*) AS rows_loaded FROM stg_agency UNION ALL
SELECT 'stg_calendar', COUNT(*) FROM stg_calendar UNION ALL
SELECT 'stg_routes', COUNT(*) FROM stg_routes UNION ALL
SELECT 'stg_stops', COUNT(*) FROM stg_stops UNION ALL
SELECT 'stg_fare_attributes', COUNT(*) FROM stg_fare_attributes UNION ALL
SELECT 'stg_fare_rules', COUNT(*) FROM stg_fare_rules UNION ALL
SELECT 'stg_trips', COUNT(*) FROM stg_trips UNION ALL
SELECT 'stg_stop_times', COUNT(*) FROM stg_stop_times UNION ALL
SELECT 'stg_frequencies', COUNT(*) FROM stg_frequencies UNION ALL
SELECT 'stg_vehicles', COUNT(*) FROM stg_vehicles UNION ALL
SELECT 'stg_trip_runs', COUNT(*) FROM stg_trip_runs UNION ALL
SELECT 'stg_fare_transactions', COUNT(*) FROM stg_fare_transactions;
