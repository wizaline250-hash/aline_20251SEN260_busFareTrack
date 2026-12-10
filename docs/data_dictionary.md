# BusFareTrack Data Dictionary (`ALINE_ADMIN`)

- **PDB:** `b_20251sen260_aline_bft_db`
- **Tablespaces:** `BFT_DATA` (tables), `BFT_IDX` (indexes/constraints), `BFT_TEMP` (temp sorts)
- **Schema:** 3NF relational model for bus trip and fare-revenue monitoring

| Table | Primary Key | Key Foreign Keys & Business Rules |
| :--- | :--- | :--- |
| `OPERATORS` | `operator_id` | Unique `operator_name`; `is_active IN ('Y','N')` |
| `ROUTES` | `route_id` | FK `operator_id` -> `OPERATORS`; `base_fare_rwf > 0`; `direction IN ('OUTBOUND','INBOUND')` |
| `VEHICLES` | `vehicle_id` | FK `operator_id` -> `OPERATORS`; unique `plate_number`; `status IN ('IN_SERVICE','MAINTENANCE','OUT_OF_SERVICE')` |
| `TRIPS` | `trip_id` | FK `route_id` -> `ROUTES`, FK `vehicle_id` -> `VEHICLES`; `expected_fare_rwf >= 0` |
| `FARE_TRANSACTIONS` | `txn_id` (identity) | FK `trip_id` -> `TRIPS`; anonymized `card_hash`; `fare_amount_rwf > 0` |
| `DAILY_REVENUE` | `revenue_id` (identity) | Unique `(revenue_date, route_id, vehicle_id)`; tracks expected, actual, variance, and `is_closed` |
| `REVENUE_ALERTS` | `alert_id` (identity) | FK `route_id`, `vehicle_id`, `trip_id`; logs shortfalls (`severity`, `alert_status`) |
| `AUDIT_LOG` | `audit_id` (identity) | Records allowed/blocked actions (`was_allowed IN ('Y','N')`), actor, object, and timestamp |
