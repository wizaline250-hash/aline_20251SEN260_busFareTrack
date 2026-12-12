# Submission checklist - busFareTrack (tick only what you have really done)

## Phase I
- [ ] Draw.io diagram published, link tested in incognito, link pasted in README (section "Phase I")
- [x] `docs/business_process/business_process_diagram.pdf` and `business_process_explanation.pdf`

## Phase II
- [x] Raw data in `data/raw/` (5,826 records in loaded files), untouched
- [x] `data/dataset_card.md` with counts (confirm licence text)
- [x] `docs/design/normalization.md` (+ completed field mapping)
- [ ] **`docs/design/erd.png` in crow's-foot notation** (the old `erd.drawio.png` is Chen notation with diamonds and shows only 6 tables) + the editable source file

## Phase III
- [ ] Replace `<CDB_SEED_PATH>` / `<datafile_path>` in `01_create_pdb.sql` and `03_tablespaces.sql`
- [ ] Screenshot: connected AS `ALINE_ADMIN` (old one shows `SYS`)
- [ ] Screenshot: tablespaces **with PDB name** (old one has none)
- [ ] Screenshot: EM Express **tablespaces page** at https://localhost:5560/em
- [ ] Screenshot: archive log mode query

## Phase IV
- [ ] ERD matches `docs/design/data_dictionary.md` (relationship table in section 4)
- [ ] Screens of: 02_constraints status, 08_constraint_tests, 09_cascade_tests, 11_index_plan_demo (before/after), 04_views output, `cleaning_log`, 10_validation
- [ ] Row counts 100-500+ shown for the main tables

## Phase V
- [ ] `plsql/00_run_all.sql` -> `user_objects` all VALID and `user_errors` empty (screenshot)
- [ ] `tests/00..04` all PASS (screenshots) + `tests/test_results_recorded.txt`
- [ ] Window-function results (screenshot of `plsql/analytics/01_window_functions.sql`)

## Phase VI
- [ ] Triggers created, holidays seeded, roles/users created
- [ ] `tests/phase6/10_rule_tests.sql` screenshots (weekday denied x3, weekend allowed, holiday denied)
- [ ] `queries/audit_log_queries.sql` screenshot
- [ ] `trace/tkprof_txn1.txt` and `tkprof_txn2.txt` generated
- [ ] `plsql/security/03_sqli_and_access_tests.sql` screenshots
- [ ] `docs/phase6_report.pdf` finished (fill section 4 table and section 8 feedback)

## All phases
- [ ] Every script starts with the header (name, ID, group, project) - done for all scripts here
- [ ] Group letter in headers and PDB name is the one your instructor assigned
