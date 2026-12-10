-- =============================================================================
-- Project: busFareTrack (Kigali Transit & Bus Fare Monitoring System)
-- PDB:     b_20251sen260_aline_bft_db
-- Schema:  ALINE_ADMIN
-- File:    database/ddl/03_indexes.sql
-- Purpose: Create foreign key, composite, and function-based indexes in BFT_IDX
-- =============================================================================

SET SERVEROUTPUT ON;

SELECT SYS_CONTEXT('USERENV', 'CON_NAME') AS current_pdb,
       SYS_CONTEXT('USERENV', 'SESSION_USER') AS current_user,
       SYSTIMESTAMP AS execution_time
FROM dual;

CREATE INDEX idx_stops_parent_station
    ON stops (parent_station)
    TABLESPACE bft_idx;

CREATE INDEX idx_routes_agency_id
    ON routes (agency_id)
    TABLESPACE bft_idx;

CREATE INDEX idx_fare_attr_agency_id
    ON fare_attributes (agency_id)
    TABLESPACE bft_idx;

CREATE INDEX idx_fare_rules_fare_id
    ON fare_rules (fare_id)
    TABLESPACE bft_idx;

CREATE INDEX idx_fare_rules_route_id
    ON fare_rules (route_id)
    TABLESPACE bft_idx;

CREATE INDEX idx_trips_route_id
    ON trips (route_id)
    TABLESPACE bft_idx;

CREATE INDEX idx_trips_service_id
    ON trips (service_id)
    TABLESPACE bft_idx;

CREATE INDEX idx_stop_times_stop_id
    ON stop_times (stop_id)
    TABLESPACE bft_idx;

CREATE INDEX idx_stops_zone_lat_lon
    ON stops (zone_id, stop_lat, stop_lon)
    TABLESPACE bft_idx;

CREATE INDEX idx_fare_rules_od_route
    ON fare_rules (origin_id, destination_id, route_id)
    TABLESPACE bft_idx;

CREATE INDEX idx_trips_route_dir_service
    ON trips (route_id, direction_id, service_id)
    TABLESPACE bft_idx;

CREATE INDEX idx_stop_times_stop_arr
    ON stop_times (stop_id, arrival_time, trip_id)
    TABLESPACE bft_idx;

CREATE INDEX idx_stops_name_upper
    ON stops (UPPER(TRIM(stop_name)))
    TABLESPACE bft_idx;

CREATE INDEX idx_routes_short_upper
    ON routes (UPPER(TRIM(route_short_name)))
    TABLESPACE bft_idx;

SELECT index_name,
       table_name,
       index_type,
       tablespace_name,
       status
FROM user_indexes
WHERE index_name NOT LIKE 'SYS_%'
ORDER BY table_name, index_name;
