# Project audit - busFareTrack vs Phase I-VI requirements

Legend: OK = already fine - FIXED = existed but was wrong, corrected - NEW = was missing, created - YOU = only you can do it (screenshots, drawing, running on your Oracle).

## The biggest problem (affected Phases IV-VI)
The repository contained **two different, incompatible databases**. `01_create_tables.sql` built the *fare-monitoring* tables (operators, vehicles, trips with `vehicle_id`, ...). But `03_indexes.sql`, `04_views.sql`, the Kigali load script, `test_constraints.sql` and `pkg_bft_fare_mgmt` used the *GTFS* tables (agency, stops, stop_times, fare_rules...), which **no script ever created**. `routes` and `trips` existed in both with different columns, so nothing could run end to end. The load script also inserted a few invented rows instead of loading the real raw files. I merged the two designs into one schema of 17 tables (9 real GTFS + 3 simulated operational + revenue/alerts/audit/holidays/settings). Your old files are in `archive/old_schema/`.

## Phase I - Business process
| Requirement | Status |
|---|---|
| Diagram PDF + one-page explanation in `docs/business_process/` | OK (explanation covers actors, flow, data activities) |
| README section "Phase I - Business Process Modeling" with tool + **published link** | NEW section added; **YOU** paste the draw.io link and test it in incognito |
| Folder names | FIXED in README: real folders are `docs/Research` and `docs/Presentation` (capital letters) - README said lowercase, which breaks links on GitHub |

## Phase II - Data and design
| Requirement | Status |
|---|---|
| Raw data >= 500 records, untouched | OK (git shows "modified" only from CRLF line endings; content unchanged) |
| Dataset card with **counts** | FIXED: it said "count to verify"; now 17 measured counts (1,749 "Unknown" stops, 9 orphan fare rules, ...). **YOU** paste the licence text |
| README data source | FIXED: it still claimed the Salvador `suntdataset` and "not from Rwanda"; `get_data.py` archived |
| normalization.md UNF->3NF | OK; example rows in the 2NF table do not match real rows (e.g. fare 1 / stop "chuk") - tidy if you present it |
| Field mapping for every raw field | FIXED: 4 files (agency, calendar, trips, frequencies) and shapes/calendar_dates were missing; added |
| Logical ERD in **crow's-foot** + `erd.png` | **Not met**: `erd.drawio.png` is Chen notation (diamonds), 6 tables, wrong file name. **YOU** redraw it (see below) |
| Logical data dictionary | superseded by the Phase IV one |

## Phase III - PDB
| Requirement | Status |
|---|---|
| PDB name pattern, <= 30 chars, lowercase | OK `b_20251sen260_aline_bft_db` (26 chars) - the first letter must be your real group letter |
| `02_create_user.sql` | FIXED: it ran `CREATE USER aline_admin` again although `01` already created it -> ORA-01920 |
| `05_verify.sql` EM port | FIXED: port was set from `CDB$ROOT`; task says configure it for the PDB |
| Header: name/ID/group/project | FIXED typo "UWINAMA" -> "Uwimana"; project name completed; added to `backup/` scripts |
| Placeholders `<CDB_SEED_PATH>`, `<datafile_path>` | **YOU** replace with your real paths |
| Screenshots | `01_pdb_verify.PNG` shows **SYS**, not ALINE_ADMIN (the `sqlplus` command had a typo); `02_tablespaces.PNG` has **no PDB name**; `03_em_or_dba.PNG` is the EM home page, not the **tablespaces page**. **YOU** retake all three |
| Archive log (check + 3-5 line comment + enable steps) | OK |

## Phase IV - Tables, loading, validation
| Task | Before | Now |
|---|---|---|
| 1 ERD (crow's-foot, matches tables, delete rules labelled) | missing | **YOU** draw it from `docs/design/data_dictionary.md` section 4, or import the finished tables into SQL Developer Data Modeler |
| 2 Table justification, 3NF, keys, data dictionary with Why column | partial (old table list) | NEW `docs/design/data_dictionary.md` (generated from the same spec as the DDL, so it always matches) |
| 3 Tables + all constraint types, **named**, enabled & validated | tables existed only for the old schema; NOT NULLs were `SYS_C` | NEW `ddl/01-02` (every constraint named incl. `nn_`, 19 FK, 31 CK, `ENABLE VALIDATE`) + `08_constraint_tests.sql` |
| 4 Delete rules (CASCADE, SET NULL, NO ACTION), decision table, demo, key-update note | 1 SET NULL only, no demo | NEW: 4 CASCADE, 1 SET NULL, 14 NO ACTION; `09_cascade_tests.sql` |
| 5 Indexes (all FKs, composite, function-based, in `bft_idx`, plan before/after) | indexes on tables that did not exist | NEW `03_indexes.sql` + `11_index_plan_demo.sql` |
| 6 Views (join, GROUP BY, READ ONLY / CHECK OPTION) | views on missing tables; CHECK OPTION view used a column that does not exist | NEW `04_views.sql`, 4 views |
| 7 Staging (all text) | missing | NEW `05_staging_load.sql` + SQL*Loader files `data/ctl/*.ctl` |
| 8 Cleaning with counts | missing | NEW `06_clean.sql` -> `CLEANING_LOG` |
| 9 Parent-first load of the real data | fake sample rows | NEW `07_load_tables.sql` |
| 10 Validation, joins/GROUP BY/subqueries, 100-500+ rows | missing | NEW `10_validation.sql`, `queries/01-05` |
Deliverable names `database/dml/05..07` and `database/tests/08..10` now match the brief exactly.

## Phase V - PL/SQL
| Requirement | Before | Now |
|---|---|---|
| 3-5 procedures, 3-5 functions, 1 package, cursor | old package used old tables; `pkg_bft_fare_mgmt` had **invalid SQL** (`FETCH FIRST ... IS NOT NULL OR ROWNUM = 1`) | NEW 5 + 5 objects, 2 packages, explicit cursor with BULK COLLECT; invalid package archived |
| 3-5 window functions with business question | missing | NEW `analytics/01_window_functions.sql` (5) |
| Exception handling everywhere; COMMIT placement; hard-coded 5000 / 0.30 | COMMIT inside `close_day`, constants in code | FIXED: caller commits, constants in `SETTINGS` |
| `plsql/README.md` (8 design answers) | missing | NEW |
| `plsql/procedures|functions|packages` one script per object | files were in `database/plsql/` | NEW folders at repo root |
| `tests/` with recorded expected vs actual | one demo script | NEW 4 scripts, 44 recorded tests in `TEST_RESULTS` |

## Phase VI - Triggers and auditing
| Requirement | Status |
|---|---|
| HOLIDAYS table + audit table (user, time, table, operation, ALLOWED/DENIED) | NEW (`AUDIT_LOG.result` is now ALLOWED/DENIED; it used `Y/N` before) |
| Weekday/holiday function, simple + compound triggers, clear messages, log every attempt | NEW `plsql/triggers/` (old trigger only capped tariffs; no date rule existed) |
| Denied attempt still saved | NEW autonomous-transaction logger |
| SQL Trace + TKPROF of 2 transactions | scripts NEW; **YOU** run them and generate the `.txt` outputs |
| Security + SQL injection | NEW roles/users/profile, `pkg_bft_reports` with binds + whitelist, test script |
| `docs/phase6_report.pdf` | NEW draft `docs/phase6_report.md` with answers 1-7; **YOU** add screenshots, the TKPROF table and your own feedback (section 8), then export to PDF |

## What I could not do
* I have no Oracle database here, so **none of the SQL/PL/SQL has been executed**. I parser-checked the plain SQL (DDL, views, queries), re-derived all expected counts from your raw files with Python, and reviewed the PL/SQL by hand. Expect to fix a typo or two when you first run it - paste any ORA- error to me.
* Screenshots, the crow's-foot ERD, the published draw.io link and TKPROF files must come from you.
* The GTFS feed has no passengers or buses, so those rows are simulated (and declared as such everywhere).

## Decisions you should check
1. **Owner exemption:** `ALINE_ADMIN` is exempt from the weekday/holiday rule (otherwise you could not maintain the system on a weekday); employees (`BFT_EMPLOYEE`) are not. Remove the exemption in `prc_enforce_change_rule` if your instructor wants it applied to everyone.
2. **"Upcoming month":** implemented as 1st of this month to end of next month (explained in the report).
3. **Holiday list:** only fixed-date holidays are seeded; add Good Friday, Easter Monday, Eid and Umuganura from the official calendar.
4. **Group letter:** scripts say Group B and the PDB starts with `b_`; the PDB name must start with the group you were assigned.
