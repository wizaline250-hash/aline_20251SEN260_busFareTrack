/* =============================================================================
   Name:         Uwimana Aline
   Student ID:   20251SEN260
   Group:        B
   Project:      busFareTrack (Public Bus Trip and Fare/Revenue Monitor)
   PDB / Schema: b_20251sen260_aline_bft_db / ALINE_ADMIN
   Script:       database/dml/08_seed_settings.sql
   Purpose:      Seed the SETTINGS table (values that must not be hard-coded in PL/SQL).
   ============================================================================= */

INSERT INTO settings (setting_key, setting_value, description) VALUES ('MAX_FARE_RWF',    '1000', 'Highest single fare accepted by record_fare / update_tariff (RWF).');
INSERT INTO settings (setting_key, setting_value, description) VALUES ('ALERT_HIGH_PCT',  '30',   'Shortfall percent at or above which an alert is HIGH.');
INSERT INTO settings (setting_key, setting_value, description) VALUES ('ALERT_MEDIUM_PCT','10',   'Shortfall percent at or above which an alert is MEDIUM (smaller shortfalls raise no alert).');
INSERT INTO settings (setting_key, setting_value, description) VALUES ('TEST_MODE',       'N',    'Y lets set_test_date override today for Phase VI testing (keep N in production).');
COMMIT;
SELECT setting_key, setting_value FROM settings ORDER BY setting_key;
