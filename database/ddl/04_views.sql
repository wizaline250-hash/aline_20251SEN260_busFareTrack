-- =============================================================================
-- Project: busFareTrack (Kigali Transit & Bus Fare Monitoring System)
-- PDB:     b_20251sen260_aline_bft_db
-- Schema:  ALINE_ADMIN
-- File:    database/ddl/04_views.sql
-- Purpose: Create operational reporting, aggregated summary, and guarded views
-- =============================================================================

SET SERVEROUTPUT ON;

CREATE OR REPLACE VIEW vw_kigali_route_fare_details AS
SELECT a.agency_id,
       a.agency_name,
       r.route_id,
       r.route_short_name,
       r.route_long_name,
       r.route_type,
       r.is_active,
       fr.fare_rule_id,
       fr.origin_id,
       fr.destination_id,
       fr.contains_id,
       fa.fare_id,
       fa.price           AS fare_rwf,
       fa.currency_type,
       fa.payment_method,
       fa.transfers,
       fa.transfer_duration,
       fa.effective_from
FROM routes r
JOIN agency a
  ON r.agency_id = a.agency_id
LEFT JOIN fare_rules fr
  ON fr.route_id = r.route_id
LEFT JOIN fare_attributes fa
  ON fa.fare_id = fr.fare_id;

CREATE OR REPLACE VIEW vw_agency_fare_summary AS
SELECT a.agency_id,
       a.agency_name,
       COUNT(DISTINCT r.route_id)                  AS total_routes,
       COUNT(DISTINCT t.trip_id)                   AS total_scheduled_trips,
       COUNT(DISTINCT st.stop_id)                  AS stops_served,
       COUNT(DISTINCT fa.fare_id)                  AS fare_tiers_count,
       ROUND(MIN(fa.price), 2)                     AS min_fare_rwf,
       ROUND(AVG(fa.price), 2)                     AS avg_fare_rwf,
       ROUND(MAX(fa.price), 2)                     AS max_fare_rwf
FROM agency a
LEFT JOIN routes r
  ON r.agency_id = a.agency_id
LEFT JOIN trips t
  ON t.route_id = r.route_id
LEFT JOIN stop_times st
  ON st.trip_id = t.trip_id
LEFT JOIN fare_attributes fa
  ON fa.agency_id = a.agency_id
GROUP BY a.agency_id,
         a.agency_name;

CREATE OR REPLACE VIEW vw_trip_stop_schedule AS
SELECT t.trip_id,
       r.route_short_name,
       r.route_long_name,
       t.direction_id,
       t.trip_headsign,
       c.service_id,
       c.start_date,
       c.end_date,
       st.stop_sequence,
       s.stop_id,
       s.stop_name,
       s.zone_id,
       st.arrival_time,
       st.departure_time,
       st.shape_dist_traveled
FROM stop_times st
JOIN trips t
  ON st.trip_id = t.trip_id
JOIN routes r
  ON t.route_id = r.route_id
JOIN calendar c
  ON t.service_id = c.service_id
JOIN stops s
  ON st.stop_id = s.stop_id;

CREATE OR REPLACE VIEW vw_rwf_tariff_catalog AS
SELECT fare_id,
       agency_id,
       price,
       currency_type,
       payment_method,
       transfers,
       transfer_duration,
       effective_from
FROM fare_attributes
WHERE currency_type = 'RWF'
WITH READ ONLY;

CREATE OR REPLACE VIEW vw_active_kigali_routes AS
SELECT route_id,
       agency_id,
       route_short_name,
       route_long_name,
       route_type,
       is_active
FROM routes
WHERE is_active IN ('Y', 'N')
WITH CHECK OPTION;

SELECT view_name,
       read_only
FROM user_views
ORDER BY view_name;
