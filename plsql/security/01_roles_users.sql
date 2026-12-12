/* =============================================================================
   Name:         Uwimana Aline
   Student ID:   20251SEN260
   Group:        B
   Project:      busFareTrack (Public Bus Trip and Fare/Revenue Monitor)
   PDB / Schema: b_20251sen260_aline_bft_db / ALINE_ADMIN
   Script:       plsql/security/01_roles_users.sql
   Purpose:      Task 6: least-privilege access control - roles, users, profile (password policy) and the audit summary view. Run as ALINE_ADMIN.
   ============================================================================= */


-- Lab-only passwords (as in Phase III). On a real system use strong passwords stored in a vault.
CREATE ROLE bft_employee_role;
CREATE ROLE bft_auditor_role;

-- employees: operate the system, but cannot read the audit log, change tariffs directly, or touch holidays/settings
GRANT SELECT ON routes TO bft_employee_role;
GRANT SELECT ON stops TO bft_employee_role;
GRANT SELECT ON trips TO bft_employee_role;
GRANT SELECT ON trip_runs TO bft_employee_role;
GRANT SELECT ON agency TO bft_employee_role;
GRANT SELECT ON fare_rules TO bft_employee_role;
GRANT SELECT ON vw_route_fare_overview TO bft_employee_role;
GRANT SELECT ON vw_daily_route_revenue TO bft_employee_role;
GRANT SELECT ON vw_tariff_catalog TO bft_employee_role;
GRANT SELECT, INSERT, UPDATE, DELETE ON vehicles           TO bft_employee_role;
GRANT SELECT, INSERT, UPDATE, DELETE ON fare_transactions  TO bft_employee_role;
GRANT SELECT, INSERT, UPDATE, DELETE ON revenue_alerts     TO bft_employee_role;
GRANT EXECUTE ON pkg_bft_revenue             TO bft_employee_role;
GRANT EXECUTE ON prc_resolve_alert           TO bft_employee_role;
GRANT EXECUTE ON prc_update_vehicle_status   TO bft_employee_role;
GRANT EXECUTE ON pkg_bft_calendar            TO bft_employee_role;    -- set_test_date still needs SETTINGS.TEST_MODE = 'Y'
GRANT EXECUTE ON pkg_bft_reports             TO bft_employee_role;

-- auditor: read-only
CREATE OR REPLACE VIEW vw_audit_summary AS
SELECT db_user, object_name, action_type, result, COUNT(*) AS attempts, MIN(event_time) AS first_attempt, MAX(event_time) AS last_attempt
FROM   audit_log
GROUP  BY db_user, object_name, action_type, result;
GRANT SELECT ON audit_log TO bft_auditor_role;
GRANT SELECT ON vw_audit_summary TO bft_auditor_role;
GRANT SELECT ON holidays TO bft_auditor_role;
GRANT SELECT ON vehicles TO bft_auditor_role;
GRANT SELECT ON vw_daily_route_revenue TO bft_auditor_role;

CREATE PROFILE bft_profile LIMIT
    FAILED_LOGIN_ATTEMPTS 5 PASSWORD_LOCK_TIME 1/24 PASSWORD_LIFE_TIME 90 PASSWORD_REUSE_MAX 5 SESSIONS_PER_USER 3;

CREATE USER bft_employee IDENTIFIED BY "Employee#2026" PROFILE bft_profile DEFAULT TABLESPACE bft_data TEMPORARY TABLESPACE bft_temp;
CREATE USER bft_auditor  IDENTIFIED BY "Auditor#2026"  PROFILE bft_profile DEFAULT TABLESPACE bft_data TEMPORARY TABLESPACE bft_temp;
GRANT CREATE SESSION, bft_employee_role TO bft_employee;
GRANT CREATE SESSION, bft_auditor_role  TO bft_auditor;

-- synonyms are not used on purpose: users must write ALINE_ADMIN.<object>, which keeps the owner of every object visible.
SELECT grantee, privilege, table_name FROM dba_tab_privs WHERE grantee IN ('BFT_EMPLOYEE_ROLE','BFT_AUDITOR_ROLE') ORDER BY grantee, table_name, privilege;
SELECT username, profile, account_status FROM dba_users WHERE username IN ('BFT_EMPLOYEE','BFT_AUDITOR');
