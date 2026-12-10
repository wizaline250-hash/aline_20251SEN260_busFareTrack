# Oracle APEX Dashboard Guide — BusFareTrack

## Dashboard Design
- **Purpose:** Live operational dashboard connected to Oracle PDB `b_20251sen260_aline_bft_db` (`ALINE_ADMIN`) showing revenue by route and day, trips per bus, and open revenue alerts.
- **Business Rules Encapsulation:** All fare validation, closed-day guards, daily revenue aggregation (`close_day`), and shortfall alert generation remain inside PL/SQL (`bus_revenue_pkg` and `trg_guard_fare_txn`) rather than APEX front-end logic.

## Recommended APEX Pages & Regions
1. **Home / Executive Overview:**
   - **KPI Cards:** Total Actual Revenue (RWF), Total Expected Revenue (RWF), Open Alerts Count, and Open Shortfall (RWF).
   - **Chart (Bar / Combo):** Expected vs. Actual Revenue by Route and Day (`DAILY_REVENUE`).
2. **Fleet & Trip Activity:**
   - **Interactive Report:** Trips per bus, plate number, service status (`IN_SERVICE` / `MAINTENANCE`), fare validation count, and collected RWF (`VEHICLES`, `TRIPS`, `FARE_TRANSACTIONS`).
3. **Revenue Leakage Alerts & Audit:**
   - **Interactive Report:** Open revenue alerts ranked by `shortfall_rwf` and `severity` (`REVENUE_ALERTS`), paired with `AUDIT_LOG` for blocked/allowed attempts.
