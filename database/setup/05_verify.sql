/*
  Name:         UWINAMA Aline
  Student ID:   20251SEN260
  Group:        B
  Project Name: busFareTrack
  Script:       05_verify.sql
*/

ALTER SESSION SET CONTAINER = CDB$ROOT;

EXEC DBMS_XDB_CONFIG.SETHTTPSPORT(5560);
SELECT DBMS_XDB_CONFIG.GETHTTPSPORT AS https_port FROM dual;

ALTER SESSION SET CONTAINER = b_20251sen260_aline_bft_db;

SELECT SYS_CONTEXT('USERENV', 'CON_NAME') AS current_pdb,
       SYS_CONTEXT('USERENV', 'SESSION_USER') AS current_user,
       SYSTIMESTAMP AS check_timestamp
FROM dual;

SELECT tablespace_name, contents, status
FROM dba_tablespaces
ORDER BY tablespace_name;

SELECT df.tablespace_name,
       df.file_name,
       ROUND(df.bytes / 1024 / 1024, 2) AS size_mb,
       df.autoextensible,
       ROUND(df.increment_by * ts.block_size / 1024 / 1024, 2) AS next_mb,
       ROUND(df.maxbytes / 1024 / 1024, 2) AS max_mb
FROM dba_data_files df
JOIN dba_tablespaces ts ON df.tablespace_name = ts.tablespace_name
UNION ALL
SELECT tf.tablespace_name,
       tf.file_name,
       ROUND(tf.bytes / 1024 / 1024, 2) AS size_mb,
       tf.autoextensible,
       ROUND(tf.increment_by * ts.block_size / 1024 / 1024, 2) AS next_mb,
       ROUND(tf.maxbytes / 1024 / 1024, 2) AS max_mb
FROM dba_temp_files tf
JOIN dba_tablespaces ts ON tf.tablespace_name = ts.tablespace_name
ORDER BY tablespace_name, file_name;

SELECT username, default_tablespace, temporary_tablespace
FROM dba_users
WHERE username = 'ALINE_ADMIN';