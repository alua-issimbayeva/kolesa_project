-- =====================================================================
-- Project. Part 4 — Window functions (part 2)
-- Kolesa Group database | IT3-2301 Alua Issimbayeva, Alina Zhumabek
-- Aggregate functions with ROWS and RANGE frames,
-- LAG(), LEAD(), FIRST_VALUE(), LAST_VALUE(), NTH_VALUE()
-- =====================================================================


-- Query 1. Moving average and cumulative sum of prices by model year
-- (ROWS frame: neighbouring rows and all previous rows)
SELECT Make,
       Model,
       Year,
       Price,
       ROUND(AVG(Price) OVER (ORDER BY Year
             ROWS BETWEEN 1 PRECEDING AND 1 FOLLOWING), 2)      AS Moving_Avg_3,
       SUM(Price) OVER (ORDER BY Year
             ROWS BETWEEN UNBOUNDED PRECEDING AND CURRENT ROW)  AS Cumulative_Sum,
       COUNT(*) OVER (ORDER BY Year
             ROWS BETWEEN 1 PRECEDING AND 1 FOLLOWING)          AS Rows_In_Frame
FROM Vehicles
ORDER BY Year;


-- Query 2. Difference between ROWS and RANGE when values are equal
-- (three petrol cars have the same FuelType_ID, so they are "peers")
SELECT v.Make || ' ' || v.Model                                 AS Vehicle,
       f.Type_Name                                              AS Fuel_Type,
       v.Price,
       SUM(v.Price) OVER (ORDER BY f.FuelType_ID, v.Vehicle_ID
             ROWS BETWEEN UNBOUNDED PRECEDING AND CURRENT ROW)  AS Sum_Rows,
       SUM(v.Price) OVER (ORDER BY f.FuelType_ID
             RANGE BETWEEN UNBOUNDED PRECEDING AND CURRENT ROW) AS Sum_Range,
       COUNT(*) OVER (ORDER BY f.FuelType_ID
             RANGE BETWEEN CURRENT ROW AND CURRENT ROW)         AS Peers_In_Range
FROM Vehicles v
JOIN FuelType f ON f.FuelType_ID = v.FuelType_ID
ORDER BY f.FuelType_ID, v.Vehicle_ID;


-- Query 3. Comparing each car with cars of similar age and mileage
-- (RANGE frame with numeric offsets)
SELECT Make,
       Model,
       Year,
       Mileage,
       Price,
       COUNT(*) OVER (ORDER BY Year
             RANGE BETWEEN 2 PRECEDING AND 2 FOLLOWING)          AS Cars_Within_2_Years,
       ROUND(AVG(Price) OVER (ORDER BY Year
             RANGE BETWEEN 2 PRECEDING AND 2 FOLLOWING), 2)      AS Avg_Price_Within_2_Years,
       ROUND(AVG(Price) OVER (ORDER BY Mileage
             RANGE BETWEEN 30000 PRECEDING AND 30000 FOLLOWING), 2) AS Avg_Price_Similar_Mileage
FROM Vehicles
ORDER BY Year;


-- Query 4. Sales activity in the last 45 days before each sale
-- (RANGE frame with a date interval, compared with a ROWS frame)
SELECT t.Transaction_ID,
       t.Date,
       v.Make || ' ' || v.Model                                 AS Vehicle,
       t.Sale_Price,
       COUNT(*) OVER (ORDER BY t.Date
             RANGE BETWEEN INTERVAL '45 days' PRECEDING AND CURRENT ROW) AS Sales_Last_45_Days,
       SUM(t.Sale_Price) OVER (ORDER BY t.Date
             RANGE BETWEEN INTERVAL '45 days' PRECEDING AND CURRENT ROW) AS Revenue_Last_45_Days,
       SUM(t.Sale_Price) OVER (ORDER BY t.Date
             ROWS BETWEEN 1 PRECEDING AND CURRENT ROW)          AS Revenue_Last_2_Sales
FROM Transactions t
JOIN Vehicles v ON v.Vehicle_ID = t.Vehicle_ID
ORDER BY t.Date;


-- Query 5. Comparing each sale with the previous and the next one
-- (LAG and LEAD)
SELECT t.Transaction_ID,
       t.Date,
       v.Make || ' ' || v.Model                                 AS Vehicle,
       t.Sale_Price,
       LAG(t.Sale_Price) OVER (ORDER BY t.Date)                 AS Prev_Sale_Price,
       t.Sale_Price - LAG(t.Sale_Price) OVER (ORDER BY t.Date)  AS Change_From_Prev,
       t.Date - LAG(t.Date) OVER (ORDER BY t.Date)              AS Days_Since_Prev_Sale,
       LEAD(t.Date) OVER (ORDER BY t.Date)                      AS Next_Sale_Date,
       LEAD(v.Make || ' ' || v.Model, 1, 'no more sales')
            OVER (ORDER BY t.Date)                              AS Next_Vehicle_Sold
FROM Transactions t
JOIN Vehicles v ON v.Vehicle_ID = t.Vehicle_ID
ORDER BY t.Date;


-- Query 6. Each seller's cars compared with the seller's previous
-- and next car by model year (LAG and LEAD with PARTITION BY)
SELECT u.Name                                                   AS Seller,
       v.Make || ' ' || v.Model                                 AS Vehicle,
       v.Year,
       v.Price,
       LAG(v.Make || ' ' || v.Model) OVER w                     AS Prev_Car_Of_Seller,
       LAG(v.Price, 1, 0) OVER w                                AS Prev_Price,
       v.Price - LAG(v.Price) OVER w                            AS Price_Diff,
       LEAD(v.Year) OVER w                                      AS Next_Car_Year
FROM Vehicles v
JOIN Users u ON u.User_ID = v.Seller_ID
WINDOW w AS (PARTITION BY v.Seller_ID ORDER BY v.Year)
ORDER BY Seller, v.Year;


-- Query 7. Cheapest and most expensive car for every fuel type
-- (FIRST_VALUE and LAST_VALUE; LAST_VALUE with the default frame
--  versus the full frame)
SELECT f.Type_Name                                              AS Fuel_Type,
       v.Make || ' ' || v.Model                                 AS Vehicle,
       v.Price,
       FIRST_VALUE(v.Make || ' ' || v.Model) OVER (
            PARTITION BY f.Type_Name ORDER BY v.Price)          AS Cheapest_In_Fuel,
       LAST_VALUE(v.Make || ' ' || v.Model) OVER (
            PARTITION BY f.Type_Name ORDER BY v.Price)          AS Last_Value_Default_Frame,
       LAST_VALUE(v.Make || ' ' || v.Model) OVER (
            PARTITION BY f.Type_Name ORDER BY v.Price
            ROWS BETWEEN UNBOUNDED PRECEDING AND UNBOUNDED FOLLOWING) AS Most_Expensive_In_Fuel,
       v.Price - FIRST_VALUE(v.Price) OVER (
            PARTITION BY f.Type_Name ORDER BY v.Price)          AS Diff_From_Cheapest
FROM Vehicles v
JOIN FuelType f ON f.FuelType_ID = v.FuelType_ID
ORDER BY f.Type_Name, v.Price;


-- Query 8. The second most expensive car in the catalog and of each seller
-- (NTH_VALUE with the full frame)
SELECT u.Name                                                   AS Seller,
       v.Make || ' ' || v.Model                                 AS Vehicle,
       v.Price,
       NTH_VALUE(v.Make || ' ' || v.Model, 2) OVER (
            ORDER BY v.Price DESC
            ROWS BETWEEN UNBOUNDED PRECEDING AND UNBOUNDED FOLLOWING) AS Second_Most_Expensive_All,
       NTH_VALUE(v.Price, 2) OVER (
            ORDER BY v.Price DESC
            ROWS BETWEEN UNBOUNDED PRECEDING AND UNBOUNDED FOLLOWING) AS Second_Price_All,
       NTH_VALUE(v.Make || ' ' || v.Model, 2) OVER (
            PARTITION BY v.Seller_ID ORDER BY v.Price DESC
            ROWS BETWEEN UNBOUNDED PRECEDING AND UNBOUNDED FOLLOWING) AS Second_Most_Expensive_Of_Seller
FROM Vehicles v
JOIN Users u ON u.User_ID = v.Seller_ID
ORDER BY Seller, v.Price DESC;
