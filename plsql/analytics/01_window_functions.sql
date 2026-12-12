/* =============================================================================
   Name:         Uwimana Aline
   Student ID:   20251SEN260
   Group:        B
   Project:      busFareTrack (Public Bus Trip and Fare/Revenue Monitor)
   PDB / Schema: b_20251sen260_aline_bft_db / ALINE_ADMIN
   Script:       plsql/analytics/01_window_functions.sql
   Purpose:      Five window-function queries on vw_daily_route_revenue / fare data. Each states the business question and the decision it supports.
   ============================================================================= */


SET LINESIZE 180
SET PAGESIZE 60

-- Q1 RANK: Which routes earned the most over the whole period?
-- Decision: put the extra buses on the top-ranked routes; review the bottom ranks for cancellation or re-timing.
SELECT route_short_name,
       SUM(actual_rwf)                                   AS total_rwf,
       RANK() OVER (ORDER BY SUM(actual_rwf) DESC)       AS revenue_rank
FROM   vw_daily_route_revenue
GROUP  BY route_id, route_short_name
ORDER  BY revenue_rank
FETCH FIRST 15 ROWS ONLY;

-- Q2 LAG: How did each route's revenue change compared with its previous operating day?
-- Decision: a sharp negative change flags a possible validator fault or missing taps the same week, not at month end.
SELECT route_short_name, run_date, actual_rwf,
       LAG(actual_rwf) OVER (PARTITION BY route_id ORDER BY run_date)                       AS previous_day_rwf,
       actual_rwf - LAG(actual_rwf) OVER (PARTITION BY route_id ORDER BY run_date)           AS change_rwf
FROM   vw_daily_route_revenue
ORDER  BY route_short_name, run_date
FETCH FIRST 30 ROWS ONLY;

-- Q3 RUNNING TOTAL: How much has the network collected so far, day by day?
-- Decision: compare the running total with the monthly target to decide whether to tighten fare inspection.
SELECT run_date,
       SUM(actual_rwf)                                              AS day_rwf,
       SUM(SUM(actual_rwf)) OVER (ORDER BY run_date)                AS running_total_rwf
FROM   vw_daily_route_revenue
GROUP  BY run_date
ORDER  BY run_date;

-- Q4 NTILE: Which buses are in the bottom quarter for collected-vs-expected revenue?
-- Decision: inspect validators and drivers of quartile-4 buses first (likely leakage).
SELECT vehicle_id, plate_number, collected_rwf, expected_rwf, collection_pct,
       NTILE(4) OVER (ORDER BY collection_pct DESC) AS quartile      -- 1 = best, 4 = worst
FROM  (SELECT v.vehicle_id, v.plate_number,
              SUM(NVL(f.collected, 0))                                         AS collected_rwf,
              SUM(tr.expected_revenue_rwf)                                     AS expected_rwf,
              ROUND(SUM(NVL(f.collected, 0)) / NULLIF(SUM(tr.expected_revenue_rwf), 0) * 100, 1) AS collection_pct
       FROM   trip_runs tr JOIN vehicles v ON v.vehicle_id = tr.vehicle_id
       LEFT JOIN (SELECT run_id, SUM(amount_rwf) AS collected FROM fare_transactions WHERE txn_status = 'VALID' GROUP BY run_id) f ON f.run_id = tr.run_id
       WHERE  tr.run_status <> 'CANCELLED'
       GROUP  BY v.vehicle_id, v.plate_number)
ORDER  BY quartile, collection_pct;

-- Q5 LEAD + moving average: Is a route's revenue trending down? (next day's value and 3-day average)
-- Decision: a falling 3-day average on a route signals declining ridership; adjust frequency (headway) for that route.
SELECT route_short_name, run_date, actual_rwf,
       LEAD(actual_rwf) OVER (PARTITION BY route_id ORDER BY run_date)                       AS next_day_rwf,
       ROUND(AVG(actual_rwf) OVER (PARTITION BY route_id ORDER BY run_date ROWS BETWEEN 2 PRECEDING AND CURRENT ROW), 0) AS avg_3_days_rwf
FROM   vw_daily_route_revenue
ORDER  BY route_short_name, run_date
FETCH FIRST 30 ROWS ONLY;
