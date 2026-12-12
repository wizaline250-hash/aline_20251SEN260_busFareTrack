# tests/ - how to run and record

Run as `ALINE_ADMIN` in the PDB, in this order: `00_setup_test_results.sql`, `01_test_functions.sql`, `02_test_procedures.sql`, `03_test_package.sql`, `04_test_transaction_rollback.sql`.

Every test writes one row to `TEST_RESULTS` (id, description, expected, actual, PASS/FAIL). Take one screenshot per script (they must show the PDB name: run `SELECT SYS_CONTEXT('USERENV','CON_NAME') FROM dual;` first) and save them in `screenshots/`.
After the last script, export the table as the recorded result:

```sql
SPOOL tests/test_results_recorded.txt
SELECT test_id, description, expected, actual, status FROM test_results ORDER BY test_id;
SPOOL OFF
```
Phase VI tests are in `tests/phase6/`. Test data lives in the year 2031 and is rolled back, so the real data is never changed. Audit rows written by the tests are kept on purpose: the audit logger commits in its own transaction.
