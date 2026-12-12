# Phase VI Report - Advanced Programming and Auditing

Uwimana Aline | 20251SEN260 | Group B | busFareTrack | PDB `b_20251sen260_aline_bft_db`

> **How to finish this file:** run the scripts, paste each screenshot where you see `[SCREENSHOT: ...]`, write section 8 in your own words, then export the file to `docs/phase6_report.pdf` (Word/Typora/VS Code "Markdown PDF"). Every screenshot must show the PDB name.

## 1. Holidays - which holidays belong to "the upcoming month"?
`fn_is_restricted_day` takes today (`pkg_bft_calendar.get_today`) and builds a window from the **first day of the current month to the last day of next month**: `TRUNC(today,'MM')` .. `LAST_DAY(ADD_MONTHS(today,1))`. A date is a HOLIDAY only if it is in the `HOLIDAYS` table and inside that window. Because Oracle's `ADD_MONTHS` and `LAST_DAY` know month lengths, the window is correct at month ends (31 Jan + 1 month = end of February) and at year end: on 10 Dec 2026 the window runs 1 Dec 2026 - 31 Jan 2027, so 1-2 Jan 2027 are inside it (proved by test T5). Holiday beats weekday, so a holiday on a weekend is still denied (26 Dec 2026, a Saturday). *Interpretation note:* the brief says "public holidays of the upcoming month"; I include the current month so that a holiday that is today is denied. If your instructor wants strictly next month only, change `v_window_start` to `TRUNC(ADD_MONTHS(v_today,1),'MM')`.
[SCREENSHOT: HOLIDAYS table + function results for 2026-12-12, 2026-12-26, 2027-01-01]

## 2. Triggers - why a compound trigger?
The three simple statement-level triggers (`trg_vehicles_rule`, `trg_fare_attributes_rule`, `trg_revenue_alerts_rule`) only need one decision per statement. On `FARE_TRANSACTIONS` I needed three moments in one trigger: **BEFORE STATEMENT** (decide once, deny early, before any row is touched), **AFTER EACH ROW** (collect how many rows and the first ids) and **AFTER STATEMENT** (write one summary audit row). With simple triggers I would need either a row trigger that decides and logs once per row (a 1,000-row `INSERT ... SELECT` would write 1,000 audit rows and repeat the same check 1,000 times) plus a separate statement trigger and a package global variable to share the counter between them (state that must be reset by hand and is easy to get wrong), or I would hit ORA-04091 (mutating table) as soon as a row trigger tried to read `FARE_TRANSACTIONS` for totals. In a compound trigger the variables are shared and reset automatically per statement, and the summary runs in AFTER STATEMENT when the table is no longer mutating.
[SCREENSHOT: trigger list from USER_TRIGGERS and the two audit rows (decision + summary) for one UPDATE]

## 3. Auditing - how is a denied attempt still saved?
A denied attempt raises an error, and the statement is rolled back, which would normally erase an audit row written in the same transaction. `pkg_bft_audit.log_event` is declared `PRAGMA AUTONOMOUS_TRANSACTION`: it runs and COMMITs in its own separate transaction *before* the error is raised, so the row survives. Its exception handler swallows its own failures so auditing can never break business work.
[SCREENSHOT: `queries/audit_log_queries.sql` showing DENIED rows with db_user = BFT_EMPLOYEE]

## 4. Performance - TKPROF comparison
Transaction 1 = 100 calls of `record_fare` (row by row). Transaction 2 = one `INSERT ... SELECT` of 100 rows. Fill this table **from your own `trace/tkprof_txn1.txt` and `tkprof_txn2.txt`** for the `INSERT INTO FARE_TRANSACTIONS` statement:

| | call | count | cpu | elapsed | query | rows |
|---|---|---|---|---|---|---|
| Txn 1 | Parse | | | | | |
| | Execute | | | | | |
| | Fetch | | | | | |
| Txn 2 | Parse | | | | | |
| | Execute | | | | | |
| | Fetch | | | | | |

Things to look for and write about: how many times each statement was parsed and executed (row-by-row repeats the same work and the trigger/audit overhead 100 times), where the elapsed time went, and what you would change (for example batch fares with one set-based insert or `FORALL`, and avoid extra lookups per row).
[SCREENSHOT: TKPROF summary of each trace file]

## 5. Access control - who can do what?
| User | Role | Can | Cannot |
|---|---|---|---|
| `ALINE_ADMIN` | DBA, owner | everything; exempt from the weekday/holiday rule (still logged) | - |
| `BFT_EMPLOYEE` | `bft_employee_role` | read reference data and views; INSERT/UPDATE/DELETE on `VEHICLES`, `FARE_TRANSACTIONS`, `REVENUE_ALERTS`; run `pkg_bft_revenue`, `prc_resolve_alert`, `prc_update_vehicle_status` | read `AUDIT_LOG`; change tariffs directly; DML on weekdays/holidays |
| `BFT_AUDITOR` | `bft_auditor_role` | read `AUDIT_LOG`, `vw_audit_summary`, `HOLIDAYS`, `VEHICLES`, revenue view | any INSERT/UPDATE/DELETE |
Enforced with roles (`plsql/security/01_roles_users.sql`), object-level grants (least privilege), a profile (5 failed logins lock the account, 90-day password life) and definer-rights packages. Two read-only views protect tariffs (`vw_tariff_catalog`) and active buses (`vw_active_vehicles`).
[SCREENSHOT: DBA_TAB_PRIVS listing; auditor UPDATE rejected with ORA-01031]

## 6. SQL injection
The only dynamic SQL is in `pkg_bft_reports` (`search_stops`, `list_routes`). Values enter as **bind variables** (`USING`), so text such as `x' OR '1'='1` is searched literally and returns 0 rows. A column name for `ORDER BY` cannot be a bind variable, so it is chosen from a fixed list and checked with `DBMS_ASSERT.SIMPLE_SQL_NAME`; `route_id; DROP TABLE agency` is rejected with ORA-20200. All other code uses static SQL, which is not injectable. The APEX queries in `queries/05_apex_dashboard_queries.sql` must also use bind items (`:P1_ROUTE`), never `&P1_ROUTE.` substitution. Tested in `plsql/security/03_sqli_and_access_tests.sql`.
[SCREENSHOT: injection attempts returning 0 rows / ORA-20200; AGENCY still has 3 rows]

## 7. Testing a date-dependent rule on a normal weekday
`pkg_bft_calendar.set_test_date(date)` makes the current session behave as if today were that date. It works only when `SETTINGS.TEST_MODE = 'Y'` (otherwise ORA-20110), so in production nobody can fake the date; the real clock is never changed. `tests/phase6/10_rule_tests.sql` tests Thursday 10-Dec-2026 (denied), Saturday 12-Dec (allowed), Saturday 26-Dec Boxing Day (denied), Friday 25-Dec (holiday message wins), 1-Jan-2027 vs 3-Jan-2027 (year change), and then turns test mode off.
[SCREENSHOT: weekday INSERT/UPDATE/DELETE denied; weekend INSERT allowed; holiday INSERT denied; clear error message]

## 8. Feedback (write this yourself)
- What worked well in this phase?
- What was difficult?
- What would you improve with more time?

## Test checklist
- [ ] INSERT, UPDATE, DELETE on a weekday denied
- [ ] INSERT on a weekend allowed
- [ ] INSERT on a holiday denied
- [ ] Every attempt in the audit log with the user's name
- [ ] Clear denial message
- [ ] TKPROF output for both transactions
- [ ] SQL injection attempt fails
- [ ] User without privileges blocked
