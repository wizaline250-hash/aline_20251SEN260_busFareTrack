# Phase V - PL/SQL Development (busFareTrack)

Student: Uwimana Aline | ID 20251SEN260 | Group B | PDB `b_20251sen260_aline_bft_db` | schema `ALINE_ADMIN`

**Run order:** `00_run_all.sql` (compiles everything, then lists `USER_OBJECTS` and `USER_ERRORS`), then `analytics/00_populate_daily_revenue.sql`, then the scripts in `../tests/`.

| Component | Required | Delivered |
|---|---|---|
| Procedures | 3-5 | `prc_update_vehicle_status`, `prc_update_tariff`, `prc_resolve_alert` (standalone) + `record_fare`, `close_day` (package) = 5 |
| Functions | 3-5 | `fn_get_setting`, `fn_get_route_fare`, `fn_is_vehicle_in_service` (standalone) + `get_route_revenue`, `get_expected_revenue` (package) = 5 |
| Package | 1 | `pkg_bft_revenue` (daily revenue cycle) and `pkg_bft_audit` (audit logger) |
| Explicit cursor | 1 | `cur_groups` in `pkg_bft_revenue.close_day`, fetched with `BULK COLLECT ... LIMIT 100` |
| Window functions | 3-5 | 5 in `analytics/01_window_functions.sql` (RANK, LAG, running SUM, NTILE, LEAD + moving AVG) |
| Exception handling | every subprogram | every object has `WHEN NO_DATA_FOUND` / `WHEN OTHERS` handlers and numbered `RAISE_APPLICATION_ERROR` messages |
| Transactions | where needed | `close_day` uses `SAVEPOINT`/`ROLLBACK TO`; the caller owns `COMMIT` |

## Design questions

**1. Which business problem does each subprogram solve, and why in the database?**
`record_fare` stores one tap and takes the amount from the official tariff, so a validator can never post a wrong price. `close_day` totals a day per route and bus, compares it with expected revenue and raises alerts - the core anti-leakage control. `get_route_revenue` / `get_expected_revenue` give the same totals to every report. `fn_get_route_fare` is the single tariff lookup. `fn_is_vehicle_in_service` is the single "may this bus take fares" check. `prc_update_vehicle_status`, `prc_update_tariff` and `prc_resolve_alert` are the only controlled ways to change a bus, a price or an alert, and each one audits itself. The logic lives in the database because Oracle APEX, the validators and any future application all hit the same tables: one copy of the rules, enforced next to the data, cannot be bypassed by a faulty client, and runs with no network round trips per row.

**2. How does the code survive a column type or size change?**
Every parameter and variable that mirrors a column uses `%TYPE` (for example `trips.trip_id%TYPE`, `fare_attributes.price%TYPE`) and cursors use `%ROWTYPE`. If a column grows from `NUMBER(8,2)` to `NUMBER(10,2)` the code recompiles with the new type and nothing is edited.

**3. Which values may change, and how are they kept out of the code?**
The fare cap (`MAX_FARE_RWF`), the alert thresholds (`ALERT_HIGH_PCT`, `ALERT_MEDIUM_PCT`) and the test switch (`TEST_MODE`) live in the `SETTINGS` table and are read with `fn_get_setting`. The audit result words are package constants (`pkg_bft_audit.c_allowed` / `c_denied`). Error numbers are listed once in this file. Changing a threshold is an `UPDATE` on one row, not a redeploy.

**4. Which Oracle errors can each subprogram raise, and what does the user see?**

| Code | Meaning (message the user sees) | Raised by |
|---|---|---|
| -20001 | Unknown trip run | record_fare |
| -20002 | Vehicle not IN_SERVICE / run cancelled | record_fare, trg_fare_txn_guard |
| -20003 | Day already closed | record_fare, close_day, trg_fare_txn_guard |
| -20004 | Invalid price / missing card hash | prc_update_tariff, record_fare |
| -20005 | Unknown vehicle | fn_is_vehicle_in_service, prc_update_vehicle_status |
| -20006 | Invalid vehicle status | prc_update_vehicle_status |
| -20007 / -20008 | Unknown alert / alert already resolved | prc_resolve_alert |
| -20009 | Unknown fare | prc_update_tariff |
| -20010 | Price above `MAX_FARE_RWF` | prc_update_tariff, record_fare |
| -20011 | No tariff for route | fn_get_route_fare |
| -20012 | Setting not found | fn_get_setting |
| -20013 | No trip runs on that date | close_day |
| -20014 | Duplicate tap (unique constraint) | record_fare |
| -20099 | Unexpected error (original `SQLERRM` appended) | every `WHEN OTHERS` |
| -20100 / -20101 | Weekday / holiday rule (Phase VI) | prc_enforce_change_rule |

Built-in errors (`NO_DATA_FOUND`, `DUP_VAL_ON_INDEX`, ORA-02291 foreign key, ORA-02290 check) are caught and turned into the numbered messages above. Application errors (-20000 to -20999) are re-raised unchanged by the `WHEN OTHERS` handlers so a clear message is never overwritten by a vague one.

**5. Where does each COMMIT happen?**
In the **calling program**, never inside the procedures. `record_fare` and `close_day` are building blocks: a caller may want to record 10 taps and close a day as one unit and undo everything if one step fails (`tests/04_test_transaction_rollback.sql` proves it). The only COMMITs inside the code are in `pkg_bft_audit.log_event` and `prc_test_log`, which are `AUTONOMOUS_TRANSACTION`s: they commit only their own audit row, so a DENIED attempt is kept even when the business transaction is rolled back. `analytics/00_populate_daily_revenue.sql` commits once after closing all days.

**6. What does each window-function result tell the business?**
(1) `RANK` of routes by revenue: where to add or remove buses. (2) `LAG` day-over-day change: a sudden drop on one route the same week points to a broken validator. (3) Running total: progress against the monthly collection target. (4) `NTILE(4)` of buses by collected/expected: quartile 4 buses are inspected first for leakage. (5) `LEAD` + 3-day moving average: whether a route is trending down and needs a different headway.

**7. How is it proved that everything compiled?**
`00_run_all.sql` ends with `SELECT ... FROM user_objects` (every row must be `VALID`) and `SELECT ... FROM user_errors` (must return no rows); each script also runs `SHOW ERRORS`. Screenshot both queries.

**8. Naming convention and why**

| Object | Prefix / style | Example |
|---|---|---|
| Procedure / function | `prc_` / `fn_` + verb phrase | `prc_resolve_alert`, `fn_get_route_fare` |
| Package | `pkg_bft_` + topic | `pkg_bft_revenue` |
| Trigger | `trg_` + table + purpose | `trg_vehicles_rule` |
| Parameter / variable | `p_` / `v_` | `p_run_id`, `v_amount` |
| Cursor / constant / type / package global | `cur_` / `c_` / `t_` / `g_` | `cur_groups`, `c_batch`, `t_ids`, `g_rows` |
| Exception | `e_` | `e_denied` |

A convention lets a reader tell a column from a parameter from a variable at a glance, prevents a parameter named like a column from silently changing a query's meaning, and lets `USER_OBJECTS` be filtered by prefix.

## Testing questions
The five questions are answered by `tests/` (see `tests/README.md`): normal inputs (tests F01-F04, P01-P02, P05, P09, K01-K05, K12-K14), edge cases at the business-rule boundaries (cap exactly 220 vs 219: K10/K11; 10 % and 30 % shortfall: K18/K20; price = cap and cap + 1: P05/P06), invalid inputs with the expected error number (F08-F11, P03-P04, P06-P08, P10-P11, K06-K09, K15-K17), every result stored as *expected vs actual* in `TEST_RESULTS`, and proof that a failed unit of work changes nothing (T01-T02).
