SET LINESIZE 170;
SET PAGESIZE 100;
COLUMN operator_name FORMAT A24;
COLUMN route_code FORMAT A8;
COLUMN route_name FORMAT A32;
COLUMN vehicle_id FORMAT A10;
COLUMN severity FORMAT A10;
COLUMN alert_status FORMAT A14;
COLUMN object_name FORMAT A20;
COLUMN action_type FORMAT A14;
COLUMN detail_message FORMAT A45;

SELECT dr.revenue_date,
       op.operator_name,
       rt.route_code,
       rt.route_name,
       dr.vehicle_id,
       dr.trip_count,
       dr.validation_count,
       dr.expected_revenue_rwf,
       dr.actual_revenue_rwf,
       dr.variance_rwf,
       CASE
           WHEN dr.expected_revenue_rwf = 0 THEN 0
           ELSE ROUND((dr.actual_revenue_rwf / dr.expected_revenue_rwf) * 100, 1)
       END AS realization_pct,
       dr.is_closed
FROM daily_revenue dr
JOIN routes rt
  ON dr.route_id = rt.route_id
JOIN operators op
  ON rt.operator_id = op.operator_id
ORDER BY dr.revenue_date DESC, dr.variance_rwf ASC, rt.route_code;

SELECT ra.alert_id,
       ra.alert_date,
       rt.route_code,
       rt.route_name,
       ra.vehicle_id,
       ra.expected_revenue_rwf,
       ra.actual_revenue_rwf,
       ra.shortfall_rwf,
       ra.severity,
       ra.alert_status,
       ra.notes
FROM revenue_alerts ra
JOIN routes rt
  ON ra.route_id = rt.route_id
ORDER BY CASE ra.severity
             WHEN 'HIGH'   THEN 1
             WHEN 'MEDIUM' THEN 2
             ELSE 3
         END,
         ra.shortfall_rwf DESC,
         ra.alert_date DESC;

SELECT rt.route_code,
       rt.route_name,
       COUNT(ra.alert_id)                 AS total_alerts,
       COUNT(CASE WHEN ra.alert_status = 'OPEN' THEN 1 END) AS open_alerts,
       NVL(SUM(ra.shortfall_rwf), 0)      AS total_shortfall_rwf,
       ROUND(NVL(AVG(ra.shortfall_rwf), 0), 2) AS avg_shortfall_rwf
FROM routes rt
LEFT JOIN revenue_alerts ra
  ON rt.route_id = ra.route_id
GROUP BY rt.route_code, rt.route_name
ORDER BY total_shortfall_rwf DESC, rt.route_code;

SELECT audit_id,
       TO_CHAR(event_timestamp, 'YYYY-MM-DD HH24:MI:SS') AS event_time,
       actor_user,
       object_name,
       action_type,
       target_key,
       was_allowed,
       detail_message
FROM audit_log
ORDER BY audit_id DESC;

SELECT object_name,
       action_type,
       COUNT(CASE WHEN was_allowed = 'Y' THEN 1 END) AS allowed_count,
       COUNT(CASE WHEN was_allowed = 'N' THEN 1 END) AS blocked_count
FROM audit_log
GROUP BY object_name, action_type
ORDER BY blocked_count DESC, object_name;
