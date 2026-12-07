-- =====================================================================
-- Project. Part 10 — Database Activity Monitoring (pg_stat_statements)
-- Kolesa Group database | IT3-2301 Alua Issimbayeva, Alina Zhumabek
-- Run as the postgres user, step by step.
-- =====================================================================


-- =====================================================================
-- STEP 1. Check that the extension is available and whether its
-- library is already loaded
-- =====================================================================
SELECT name, default_version, installed_version, comment
FROM pg_available_extensions
WHERE name = 'pg_stat_statements';

SHOW shared_preload_libraries;


-- =====================================================================
-- STEP 2. Load the library at server start
-- (only if SHOW shared_preload_libraries did NOT contain
--  pg_stat_statements; if it showed other libraries, keep them, e.g.
--  'other_lib,pg_stat_statements')
-- =====================================================================
ALTER SYSTEM SET shared_preload_libraries = 'pg_stat_statements';

-- the value is written to the file postgresql.auto.conf, but it cannot be
-- applied until the server is restarted (applied = false)
SELECT sourcefile, name, setting, applied, error
FROM pg_file_settings
WHERE name = 'shared_preload_libraries';


-- =====================================================================
-- STEP 3. Restart the PostgreSQL service (outside SQL)
-- Windows: Win+R -> services.msc -> "postgresql-x64-18" -> Restart
-- then reconnect in DBeaver.
-- =====================================================================


-- =====================================================================
-- STEP 4. Check the library and create the extension
-- =====================================================================
SHOW shared_preload_libraries;

CREATE EXTENSION IF NOT EXISTS pg_stat_statements;

SELECT extname, extversion
FROM pg_extension
WHERE extname = 'pg_stat_statements';


-- =====================================================================
-- STEP 5. Clear the statistics collected so far
-- =====================================================================
SELECT pg_stat_statements_reset();


-- =====================================================================
-- STEP 6. Workload: queries of the project from the previous parts.
-- The same query is run with different constants; pg_stat_statements
-- replaces constants with $1, $2 ... and counts them as one statement.
-- =====================================================================

-- sales report of a seller (Part 1, Export 2 / Part 8, Query 3) — 5 sellers
SELECT u.Name AS Seller, COUNT(*) AS Cars_Sold, SUM(t.Sale_Price) AS Total_Revenue
FROM Transactions t JOIN Users u ON u.User_ID = t.Seller_ID
WHERE t.Seller_ID = 2 GROUP BY u.Name;
SELECT u.Name AS Seller, COUNT(*) AS Cars_Sold, SUM(t.Sale_Price) AS Total_Revenue
FROM Transactions t JOIN Users u ON u.User_ID = t.Seller_ID
WHERE t.Seller_ID = 4 GROUP BY u.Name;
SELECT u.Name AS Seller, COUNT(*) AS Cars_Sold, SUM(t.Sale_Price) AS Total_Revenue
FROM Transactions t JOIN Users u ON u.User_ID = t.Seller_ID
WHERE t.Seller_ID = 1002 GROUP BY u.Name;
SELECT u.Name AS Seller, COUNT(*) AS Cars_Sold, SUM(t.Sale_Price) AS Total_Revenue
FROM Transactions t JOIN Users u ON u.User_ID = t.Seller_ID
WHERE t.Seller_ID = 1004 GROUP BY u.Name;
SELECT u.Name AS Seller, COUNT(*) AS Cars_Sold, SUM(t.Sale_Price) AS Total_Revenue
FROM Transactions t JOIN Users u ON u.User_ID = t.Seller_ID
WHERE t.Seller_ID = 1006 GROUP BY u.Name;

-- vehicle catalog (Part 1, Export 1 / Part 8, Query 2) — 3 models
SELECT COUNT(*) AS Cars, ROUND(AVG(Price), 2) AS Avg_Price
FROM Vehicles WHERE Make = 'Toyota' AND Model = 'Camry' AND Year BETWEEN 2019 AND 2022;
SELECT COUNT(*) AS Cars, ROUND(AVG(Price), 2) AS Avg_Price
FROM Vehicles WHERE Make = 'Toyota' AND Model = 'RAV4' AND Year BETWEEN 2019 AND 2022;
SELECT COUNT(*) AS Cars, ROUND(AVG(Price), 2) AS Avg_Price
FROM Vehicles WHERE Make = 'Kia' AND Model = 'Sportage' AND Year BETWEEN 2015 AND 2020;

-- dealership stock (Part 3, Query 3 / Part 8, Query 5) — 3 dealerships
SELECT Dealership_ID, COUNT(*) AS Car_Models, SUM(Quantity) AS Total_Cars
FROM Inventory WHERE Dealership_ID = 1 GROUP BY Dealership_ID;
SELECT Dealership_ID, COUNT(*) AS Car_Models, SUM(Quantity) AS Total_Cars
FROM Inventory WHERE Dealership_ID = 101 GROUP BY Dealership_ID;
SELECT Dealership_ID, COUNT(*) AS Car_Models, SUM(Quantity) AS Total_Cars
FROM Inventory WHERE Dealership_ID = 102 GROUP BY Dealership_ID;

-- monthly revenue for the whole period (window functions, Parts 3-4) — full table scan
SELECT DATE_TRUNC('month', Date)::date AS Month,
       SUM(Sale_Price) AS Revenue,
       SUM(SUM(Sale_Price)) OVER (ORDER BY DATE_TRUNC('month', Date)) AS Running_Revenue
FROM Transactions
GROUP BY DATE_TRUNC('month', Date)
ORDER BY Month;

-- pending payments (Part 8, Query 4)
SELECT COUNT(*) AS Pending_Payments, SUM(Amount) AS Pending_Amount
FROM Payments WHERE Status = 'Pending';


-- =====================================================================
-- STEP 7. Statistics of the project queries
-- =====================================================================
SELECT queryid,
       LEFT(REGEXP_REPLACE(query, '\s+', ' ', 'g'), 80) AS query_text,
       calls,
       ROUND(total_exec_time::numeric, 3)               AS total_ms,
       ROUND(mean_exec_time::numeric, 3)                AS mean_ms,
       rows,
       shared_blks_hit,
       shared_blks_read
FROM pg_stat_statements
WHERE dbid = (SELECT oid FROM pg_database WHERE datname = current_database())
  AND query ~* '(vehicles|transactions|inventory|payments)'
  AND query !~* 'pg_stat_statements'
ORDER BY total_exec_time DESC;


-- =====================================================================
-- STEP 8. Detailed view of one row — the seller sales report
-- (in DBeaver switch the result to Record mode to see it vertically)
-- =====================================================================
SELECT s.userid::regrole                                AS user_name,
       d.datname                                        AS database_name,
       s.toplevel,
       s.queryid,
       s.query,
       s.calls,
       ROUND(s.total_exec_time::numeric, 3)             AS total_exec_time_ms,
       ROUND(s.min_exec_time::numeric, 3)               AS min_exec_time_ms,
       ROUND(s.max_exec_time::numeric, 3)               AS max_exec_time_ms,
       ROUND(s.mean_exec_time::numeric, 3)              AS mean_exec_time_ms,
       ROUND(s.stddev_exec_time::numeric, 3)            AS stddev_exec_time_ms,
       s.rows,
       s.shared_blks_hit,
       s.shared_blks_read,
       s.shared_blks_dirtied,
       s.shared_blks_written,
       s.temp_blks_read,
       s.temp_blks_written
FROM pg_stat_statements s
JOIN pg_database d ON d.oid = s.dbid
WHERE s.query ILIKE '%Cars_Sold%Total_Revenue%Seller_ID%'
  AND s.query NOT ILIKE '%pg_stat_statements%';


-- =====================================================================
-- STEP 9. Analysis: average time and share of data read from memory
-- =====================================================================
SELECT LEFT(REGEXP_REPLACE(query, '\s+', ' ', 'g'), 60)  AS query_text,
       calls,
       ROUND(mean_exec_time::numeric, 3)                  AS mean_ms,
       ROUND((100.0 * total_exec_time / SUM(total_exec_time) OVER ())::numeric, 1) AS pct_of_total_time,
       ROUND(100.0 * shared_blks_hit
             / NULLIF(shared_blks_hit + shared_blks_read, 0), 1)       AS cache_hit_pct
FROM pg_stat_statements
WHERE dbid = (SELECT oid FROM pg_database WHERE datname = current_database())
  AND query ~* '(vehicles|transactions|inventory|payments)'
  AND query !~* 'pg_stat_statements'
ORDER BY mean_exec_time DESC;
