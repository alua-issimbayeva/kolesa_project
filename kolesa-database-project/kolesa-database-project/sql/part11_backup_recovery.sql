-- =====================================================================
-- Project. Part 11 — Backup and Recovery
-- Kolesa Group database | IT3-2301 Alua Issimbayeva, Alina Zhumabek
-- The backup and the restore are done in pgAdmin 4 (see the report);
-- this file contains the SQL code used before and after them.
-- =====================================================================


-- =====================================================================
-- TASK 1. Backup (pgAdmin: database "postgres" -> Backup...)
-- Options (Data Options tab -> Do not save): Owner, Privileges, Tablespaces
-- pgAdmin runs pg_dump with these parameters:
--   pg_dump.exe --file "C:\Users\Public\kolesa_backup\kolesa.backup"
--           --host "localhost" --port "5432" --username "postgres"
--           --no-password --role "postgres" --format=c --large-objects
--           --encoding "UTF8" --no-owner --no-privileges --no-tablespaces
--           --verbose "postgres"
-- =====================================================================


-- =====================================================================
-- TASK 2. Restore
-- 2.1 Create an empty database for the restored copy
--     (run while connected to the postgres database)
-- =====================================================================
CREATE DATABASE kolesa_restore;

-- 2.2 pgAdmin: database "kolesa_restore" -> Restore...
-- pgAdmin runs pg_restore with these parameters:
--   pg_restore.exe --host "localhost" --port "5432" --username "postgres"
--              --no-password --role "postgres" --dbname "kolesa_restore" --verbose
--              "C:\Users\Public\kolesa_backup\kolesa.backup"


-- =====================================================================
-- TASK 3. Comparison of the original and the restored database
-- Run EVERY query below twice: in the Query Tool of the database
-- "postgres" (original) and in the Query Tool of "kolesa_restore".
-- =====================================================================

-- 3.1 List of the project tables
SELECT table_name
FROM information_schema.tables
WHERE table_schema = 'public'
  AND table_type = 'BASE TABLE'
  AND table_name IN ('users', 'vehicles', 'fueltype', 'manufacturers', 'dealerships',
                     'inventory', 'transactions', 'payments', 'payment_methods',
                     'reviews', 'advertisements', 'support_tickets')
ORDER BY table_name;

-- 3.2 Number of rows in every project table
SELECT current_database() AS database_name, t.*
FROM (
          SELECT 'advertisements' AS table_name, COUNT(*) AS row_count FROM Advertisements
UNION ALL SELECT 'dealerships',     COUNT(*) FROM Dealerships
UNION ALL SELECT 'fueltype',        COUNT(*) FROM FuelType
UNION ALL SELECT 'inventory',       COUNT(*) FROM Inventory
UNION ALL SELECT 'manufacturers',   COUNT(*) FROM Manufacturers
UNION ALL SELECT 'payment_methods', COUNT(*) FROM Payment_Methods
UNION ALL SELECT 'payments',        COUNT(*) FROM Payments
UNION ALL SELECT 'reviews',         COUNT(*) FROM Reviews
UNION ALL SELECT 'support_tickets', COUNT(*) FROM Support_Tickets
UNION ALL SELECT 'transactions',    COUNT(*) FROM Transactions
UNION ALL SELECT 'users',           COUNT(*) FROM Users
UNION ALL SELECT 'vehicles',        COUNT(*) FROM Vehicles
) AS t
ORDER BY t.table_name;

-- 3.3 Contents of one table: the original vehicles from Part 0
SELECT current_database() AS database_name, v.*
FROM Vehicles v
WHERE v.Vehicle_ID <= 5
ORDER BY v.Vehicle_ID;

-- 3.4 Contents of the whole Vehicles table: number of rows and a checksum
-- (MD5 of all rows joined in the same order; equal checksums mean
--  that all 200 005 rows are exactly the same)
SELECT current_database()                                       AS database_name,
       COUNT(*)                                                AS row_count,
       MD5(STRING_AGG(v::text, '|' ORDER BY v.Vehicle_ID))     AS table_checksum
FROM Vehicles v;

-- 3.5 Effect of the backup options: privileges and owners
SELECT current_database() AS database_name,
       (SELECT COUNT(*)
        FROM information_schema.role_table_grants
        WHERE grantee IN ('kolesa_registered_users', 'kolesa_dealership_managers')) AS privileges_of_kolesa_roles,
       (SELECT STRING_AGG(DISTINCT tableowner, ', ')
        FROM pg_tables
        WHERE schemaname = 'public'
          AND tablename IN ('users', 'vehicles', 'transactions'))                   AS table_owner;
