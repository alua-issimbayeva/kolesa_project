-- =====================================================================
-- Project. Part 1 — PostgreSQL with CSV format
-- Kolesa Group database | IT3-2301 Alua Issimbayeva, Alina Zhumabek
-- =====================================================================
-- Before running: create the folder  C:\Users\Public\kolesa_exports
-- (COPY ... TO 'file' is written by the PostgreSQL server service,
--  which usually cannot write into your personal Desktop/Documents.)
-- Run as the postgres superuser (or a role granted pg_write_server_files).
-- =====================================================================


-- ---------------------------------------------------------------------
-- EXPORT 1 (Alua Issimbayeva) — Vehicle catalog for the Marketing dept.
-- Scenario: marketing wants a list of recent (2019–2022) cars on
-- petrol, diesel or hybrid fuel from sellers with Kazakhstan phone
-- numbers, showing whether each car is still available or already sold,
-- sorted from most to least expensive.
-- Used: JOIN, LEFT JOIN, WHERE, BETWEEN, IN, LIKE, CASE, ORDER BY
-- ---------------------------------------------------------------------

-- Step 1. Preview the result
SELECT v.Vehicle_ID,
       v.Make,
       v.Model,
       v.Year,
       m.Country                 AS Made_In,
       f.Type_Name               AS Fuel_Type,
       v.Mileage,
       v.Price                   AS List_Price,
       u.Name                    AS Seller,
       CASE WHEN t.Transaction_ID IS NULL THEN 'Available'
            ELSE 'Sold' END      AS Sale_Status
FROM Vehicles v
JOIN FuelType f           ON f.FuelType_ID = v.FuelType_ID
JOIN Users u              ON u.User_ID     = v.Seller_ID
LEFT JOIN Manufacturers m ON m.Name        = v.Make
LEFT JOIN Transactions t  ON t.Vehicle_ID  = v.Vehicle_ID
WHERE v.Year BETWEEN 2019 AND 2022
  AND f.Type_Name IN ('Petrol', 'Diesel', 'Hybrid')
  AND u.Phone LIKE '+77%'
ORDER BY v.Price DESC;

-- Step 2. Export to CSV  (expected server reply: COPY 4)
COPY (
    SELECT v.Vehicle_ID,
           v.Make,
           v.Model,
           v.Year,
           m.Country                 AS Made_In,
           f.Type_Name               AS Fuel_Type,
           v.Mileage,
           v.Price                   AS List_Price,
           u.Name                    AS Seller,
           CASE WHEN t.Transaction_ID IS NULL THEN 'Available'
                ELSE 'Sold' END      AS Sale_Status
    FROM Vehicles v
    JOIN FuelType f           ON f.FuelType_ID = v.FuelType_ID
    JOIN Users u              ON u.User_ID     = v.Seller_ID
    LEFT JOIN Manufacturers m ON m.Name        = v.Make
    LEFT JOIN Transactions t  ON t.Vehicle_ID  = v.Vehicle_ID
    WHERE v.Year BETWEEN 2019 AND 2022
      AND f.Type_Name IN ('Petrol', 'Diesel', 'Hybrid')
      AND u.Phone LIKE '+77%'
    ORDER BY v.Price DESC
)
TO 'C:/Users/Public/kolesa_exports/vehicle_catalog.csv'
WITH (FORMAT csv, HEADER true, DELIMITER ';', ENCODING 'UTF8');


-- ---------------------------------------------------------------------
-- EXPORT 2 (Alina Zhumabek) — Seller sales report for the Finance dept.
-- Scenario: finance wants each seller's 2025 results for non-cash,
-- completed or pending payments: number of cars sold, total revenue,
-- average discount from the list price, which cars and payment methods,
-- and the first/last sale dates — best sellers first.
-- Used: JOIN, WHERE, BETWEEN, IN, NOT LIKE, GROUP BY, aggregate
--       functions (COUNT, SUM, AVG, MIN, MAX, STRING_AGG), HAVING, ORDER BY
-- ---------------------------------------------------------------------

-- Step 1. Preview the result
SELECT u.Name                                    AS Seller,
       u.Email                                   AS Seller_Email,
       COUNT(t.Transaction_ID)                   AS Cars_Sold,
       SUM(t.Sale_Price)                         AS Total_Revenue,
       ROUND(AVG(v.Price - t.Sale_Price), 2)     AS Avg_Discount,
       STRING_AGG(v.Make || ' ' || v.Model, ', ' ORDER BY t.Date) AS Cars,
       STRING_AGG(DISTINCT pm.Method_Name, ', ') AS Payment_Methods,
       MIN(t.Date)                               AS First_Sale,
       MAX(t.Date)                               AS Last_Sale
FROM Transactions t
JOIN Users u            ON u.User_ID        = t.Seller_ID
JOIN Vehicles v         ON v.Vehicle_ID     = t.Vehicle_ID
JOIN Payments p         ON p.Transaction_ID = t.Transaction_ID
JOIN Payment_Methods pm ON pm.Method_ID     = p.Method_ID
WHERE t.Date BETWEEN '2025-01-01' AND '2025-12-31'
  AND p.Status IN ('Completed', 'Pending')
  AND pm.Method_Name NOT LIKE 'Cash%'
GROUP BY u.Name, u.Email
HAVING COUNT(t.Transaction_ID) >= 1
ORDER BY Total_Revenue DESC;

-- Step 2. Export to CSV  (expected server reply: COPY 2)
COPY (
    SELECT u.Name                                    AS Seller,
           u.Email                                   AS Seller_Email,
           COUNT(t.Transaction_ID)                   AS Cars_Sold,
           SUM(t.Sale_Price)                         AS Total_Revenue,
           ROUND(AVG(v.Price - t.Sale_Price), 2)     AS Avg_Discount,
           STRING_AGG(v.Make || ' ' || v.Model, ', ' ORDER BY t.Date) AS Cars,
           STRING_AGG(DISTINCT pm.Method_Name, ', ') AS Payment_Methods,
           MIN(t.Date)                               AS First_Sale,
           MAX(t.Date)                               AS Last_Sale
    FROM Transactions t
    JOIN Users u            ON u.User_ID        = t.Seller_ID
    JOIN Vehicles v         ON v.Vehicle_ID     = t.Vehicle_ID
    JOIN Payments p         ON p.Transaction_ID = t.Transaction_ID
    JOIN Payment_Methods pm ON pm.Method_ID     = p.Method_ID
    WHERE t.Date BETWEEN '2025-01-01' AND '2025-12-31'
      AND p.Status IN ('Completed', 'Pending')
      AND pm.Method_Name NOT LIKE 'Cash%'
    GROUP BY u.Name, u.Email
    HAVING COUNT(t.Transaction_ID) >= 1
    ORDER BY Total_Revenue DESC
)
TO 'C:/Users/Public/kolesa_exports/seller_sales_report.csv'
WITH (FORMAT csv, HEADER true, DELIMITER ';', ENCODING 'UTF8');
