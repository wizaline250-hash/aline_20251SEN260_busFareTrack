/* =============================================================================
   Name:         Uwimana Aline
   Student ID:   20251SEN260
   Group:        B
   Project:      busFareTrack (Public Bus Trip and Fare/Revenue Monitor)
   PDB / Schema: b_20251sen260_aline_bft_db / ALINE_ADMIN
   Script:       plsql/triggers/01_seed_holidays.sql
   Purpose:      Task 1: fill HOLIDAYS (the table itself is created by database/ddl/01_create_tables.sql). Fixed-date Rwandan public holidays for the rule window.
   ============================================================================= */


-- Fixed-date holidays only. Holidays that move every year (Good Friday, Easter Monday, Eid al-Fitr, Eid al-Adha, Umuganura)
-- must be added each year from the official government calendar - check them before relying on this list.
INSERT INTO holidays (holiday_date, holiday_name) VALUES (DATE '2026-12-25', 'Christmas Day');
INSERT INTO holidays (holiday_date, holiday_name) VALUES (DATE '2026-12-26', 'Boxing Day');
INSERT INTO holidays (holiday_date, holiday_name) VALUES (DATE '2027-01-01', 'New Year''s Day');
INSERT INTO holidays (holiday_date, holiday_name) VALUES (DATE '2027-01-02', 'Day after New Year');
INSERT INTO holidays (holiday_date, holiday_name) VALUES (DATE '2027-02-01', 'National Heroes Day');
COMMIT;
SELECT holiday_date, TO_CHAR(holiday_date, 'FMDay', 'NLS_DATE_LANGUAGE=ENGLISH') AS weekday, holiday_name FROM holidays ORDER BY holiday_date;
