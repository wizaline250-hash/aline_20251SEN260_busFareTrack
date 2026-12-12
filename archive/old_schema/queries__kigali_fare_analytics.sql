-- =============================================================================
-- Project: busFareTrack (Kigali Transit & Bus Fare Monitoring System)
-- PDB:     b_20251sen260_aline_bft_db
-- Schema:  ALINE_ADMIN
-- File:    queries/kigali_fare_analytics.sql
-- Purpose: Analytical queries for Kigali bus fares, corridors, and schedules
-- =============================================================================

SET LINESIZE 160
SET PAGESIZE 100
COLUMN agency_name FORMAT A38
COLUMN route_short_name FORMAT A8
COLUMN route_long_name FORMAT A36
COLUMN stop_name FORMAT A28
COLUMN trip_headsign FORMAT A26

-- Query 1: Official Kigali Bus Routes and RWF Fares by Operator
SELECT agency_name,
       route_short_name,
       route_long_name,
       origin_id,
       destination_id,
       fare_rwf,
       currency_type,
       transfers
FROM vw_kigali_route_fare_details
ORDER BY agency_name, route_short_name;

-- Query 2: Operator Fare Summary (Min, Average, Max RWF Fares & Trip Counts)
SELECT agency_id,
       agency_name,
       total_routes,
       total_scheduled_trips,
       stops_served,
       min_fare_rwf,
       avg_fare_rwf,
       max_fare_rwf
FROM vw_agency_fare_summary
ORDER BY avg_fare_rwf DESC;

-- Query 3: Ordered Stop-by-Stop Timetable for Route 101 (Nyabugogo - Remera)
SELECT route_short_name,
       trip_id,
       stop_sequence,
       stop_name,
       zone_id,
       arrival_time,
       departure_time,
       shape_dist_traveled AS km_from_origin
FROM vw_trip_stop_schedule
WHERE route_short_name = '101'
ORDER BY trip_id, stop_sequence;

-- Query 4: Busiest Kigali Stops Ranked by Number of Scheduled Departures
SELECT s.stop_id,
       s.stop_name,
       s.zone_id,
       COUNT(st.trip_id) AS scheduled_stop_events,
       DENSE_RANK() OVER (ORDER BY COUNT(st.trip_id) DESC) AS hub_rank
FROM stops s
LEFT JOIN stop_times st
  ON s.stop_id = st.stop_id
GROUP BY s.stop_id, s.stop_name, s.zone_id
ORDER BY hub_rank, s.stop_name;
