# Final Verification Checklist — aline_20251SEN260_busFareTrack

## Core Files
- [x] `README.md`
- [x] `docs/data_dictionary.md`
- [x] `docs/research/research_log.md`
- [x] `docs/apex_dashboard_guide.md`
- [x] `database/ddl/01_create_tables.sql`
- [x] `database/ddl/02_constraints.sql`
- [x] `database/dml/01_load_sample_data.sql`
- [x] `database/plsql/01_bus_revenue_pkg.sql`
- [x] `database/tests/test_bus_revenue_pkg.sql`
- [x] `database/backup/01_check_archivelog.sql`
- [x] `database/backup/02_rman_full_backup.rman`
- [x] `queries/revenue_leakage_queries.sql`
- [x] `queries/apex_dashboard_queries.sql`
- [x] `database/run_all.sql`

## Screenshots to Confirm in `screenshots/`
- [ ] `01_pdb_verify.png` — PDB `B_20251SEN260_ALINE_BFT_DB` and `ALINE_ADMIN` verified
- [ ] `02_tablespaces.png` — `BFT_DATA`, `BFT_IDX`, and `BFT_TEMP` online
- [ ] `03_em_or_dba.png` — EM Express (`https://localhost:5560/em`) or SQL Developer DBA view
- [ ] `04_tables_constraints.png` — 8 core tables in `BFT_DATA` and named constraints enabled
- [ ] `05_gtfs_row_counts.png` — Row counts across loaded tables
- [ ] `06_constraint_tests.png` — Constraint, trigger, and `bus_revenue_pkg` test outputs
- [ ] `07_plsql_package_audit.png` — `DAILY_REVENUE`, `REVENUE_ALERTS`, and `AUDIT_LOG` results
