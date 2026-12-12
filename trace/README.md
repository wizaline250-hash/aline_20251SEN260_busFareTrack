# trace/

`tkprof_txn1.txt` and `tkprof_txn2.txt` must be produced on **your** database (they are real output of your session, so they cannot be pre-written).

1. Run `trace/01_trace_transaction_1.sql` as `ALINE_ADMIN`, note the trace file path it prints.
2. In a command prompt: `tkprof <path to the BFT_TXN1 trace file> trace\tkprof_txn1.txt sys=no sort=prsela,exeela,fchela`
3. Repeat with `02_trace_transaction_2.sql` -> `tkprof_txn2.txt`.
4. Open both files and compare, for the INSERT INTO FARE_TRANSACTIONS statement: *Parse*, *Execute*, *Fetch* rows `count` and `elapsed`. Expected pattern: transaction 1 shows about 100 executions (one per call, plus the recursive audit inserts and lookups), transaction 2 shows 1 execution - but write your conclusion from YOUR numbers.
5. Screenshot the summary lines of each file (they must show the PDB name: run the `CON_NAME` query in the same window first).
