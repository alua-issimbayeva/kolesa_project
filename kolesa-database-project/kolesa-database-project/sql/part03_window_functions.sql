-- =====================================================================
-- Project. Part 3 — Window functions (part 1)
-- Kolesa Group database | IT3-2301 Alua Issimbayeva, Alina Zhumabek
-- Aggregate functions with OVER(), PARTITION BY, ORDER BY,
-- ranking functions (ROW_NUMBER, RANK, DENSE_RANK, NTILE,
-- PERCENT_RANK, CUME_DIST)
-- =====================================================================


-- Query 1. Each vehicle's price compared with the whole catalog
-- (aggregate functions with an empty OVER())
SELECT Vehicle_ID,
       Make,
       Model,
       Price,
       ROUND(AVG(Price) OVER (), 2)                     AS Avg_Price_All,
       MIN(Price) OVER ()                               AS Min_Price_All,
       MAX(Price) OVER ()                               AS Max_Price_All,
       ROUND(Price - AVG(Price) OVER (), 2)             AS Diff_From_Avg,
       ROUND(100 * Price / SUM(Price) OVER (), 2)       AS Pct_Of_Catalog_Value
FROM Vehicles
ORDER BY Price DESC;


-- Query 2. Vehicles compared within their fuel type
-- (aggregate functions with OVER (PARTITION BY ...))
SELECT v.Make,
       v.Model,
       f.Type_Name                                               AS Fuel_Type,
       v.Price,
       v.Mileage,
       COUNT(*)           OVER (PARTITION BY f.Type_Name)        AS Cars_With_This_Fuel,
       ROUND(AVG(v.Price) OVER (PARTITION BY f.Type_Name), 2)    AS Avg_Price_Fuel,
       MAX(v.Price)       OVER (PARTITION BY f.Type_Name)        AS Max_Price_Fuel,
       ROUND(AVG(v.Mileage) OVER (PARTITION BY f.Type_Name), 0)  AS Avg_Mileage_Fuel
FROM Vehicles v
JOIN FuelType f ON f.FuelType_ID = v.FuelType_ID
ORDER BY Fuel_Type, v.Price DESC;


-- Query 3. Share of each car in its dealership's stock and in the total stock
-- (several windows in one query: PARTITION BY and empty OVER())
SELECT d.Name                                                    AS Dealership,
       v.Make || ' ' || v.Model                                  AS Vehicle,
       i.Quantity,
       SUM(i.Quantity) OVER (PARTITION BY d.Dealership_ID)       AS Dealership_Total,
       ROUND(100.0 * i.Quantity
             / SUM(i.Quantity) OVER (PARTITION BY d.Dealership_ID), 2) AS Pct_Of_Dealership,
       SUM(i.Quantity) OVER ()                                   AS All_Dealerships_Total,
       ROUND(100.0 * i.Quantity / SUM(i.Quantity) OVER (), 2)    AS Pct_Of_All_Stock,
       SUM(i.Quantity * v.Price) OVER (PARTITION BY d.Dealership_ID) AS Dealership_Stock_Value
FROM Inventory i
JOIN Dealerships d ON d.Dealership_ID = i.Dealership_ID
JOIN Vehicles v    ON v.Vehicle_ID    = i.Vehicle_ID
ORDER BY d.Name, i.Quantity DESC;


-- Query 4. Running totals of sales over time
-- (aggregate functions with OVER (ORDER BY ...))
SELECT t.Transaction_ID,
       t.Date,
       b.Name                                                    AS Buyer,
       v.Make || ' ' || v.Model                                  AS Vehicle,
       t.Sale_Price,
       COUNT(*)            OVER (ORDER BY t.Date)                AS Sales_So_Far,
       SUM(t.Sale_Price)   OVER (ORDER BY t.Date)                AS Running_Revenue,
       ROUND(AVG(t.Sale_Price) OVER (ORDER BY t.Date), 2)        AS Running_Avg_Price,
       SUM(t.Sale_Price)   OVER (PARTITION BY t.Buyer_ID ORDER BY t.Date) AS Buyer_Running_Spend
FROM Transactions t
JOIN Users b    ON b.User_ID    = t.Buyer_ID
JOIN Vehicles v ON v.Vehicle_ID = t.Vehicle_ID
ORDER BY t.Date;


-- Query 5. Ranking reviewed vehicles by rating — difference between
-- ROW_NUMBER, RANK and DENSE_RANK when ratings are equal
SELECT r.Review_ID,
       v.Make || ' ' || v.Model                                  AS Vehicle,
       u.Name                                                    AS Reviewer,
       r.Rating,
       ROW_NUMBER() OVER (ORDER BY r.Rating DESC, r.Review_ID)   AS Row_Num,
       RANK()       OVER (ORDER BY r.Rating DESC)                AS Rank_Pos,
       DENSE_RANK() OVER (ORDER BY r.Rating DESC)                AS Dense_Rank_Pos
FROM Reviews r
JOIN Vehicles v ON v.Vehicle_ID = r.Vehicle_ID
JOIN Users u    ON u.User_ID    = r.User_ID
ORDER BY Row_Num;


-- Query 6. Ranking cars by price inside each manufacturer and finding
-- the most expensive car of every brand
-- (ranking functions with PARTITION BY ... ORDER BY ...)
SELECT Make,
       Model,
       Year,
       Price,
       ROW_NUMBER() OVER (PARTITION BY Make ORDER BY Price DESC) AS Rank_In_Make,
       COUNT(*)     OVER (PARTITION BY Make)                     AS Cars_Of_Make,
       CASE WHEN ROW_NUMBER() OVER (PARTITION BY Make ORDER BY Price DESC) = 1
            THEN 'Most expensive' ELSE '' END                    AS Note,
       RANK()       OVER (ORDER BY Price DESC)                   AS Overall_Rank
FROM Vehicles
ORDER BY Make, Rank_In_Make;


-- Query 7. Dividing cars into price segments with NTILE
SELECT Make,
       Model,
       Price,
       NTILE(3) OVER (ORDER BY Price)                            AS Price_Group,
       CASE NTILE(3) OVER (ORDER BY Price)
            WHEN 1 THEN 'Budget'
            WHEN 2 THEN 'Middle'
            ELSE        'Premium'
       END                                                       AS Segment
FROM Vehicles
ORDER BY Price;


-- Query 8. Relative position of each car by mileage
-- (PERCENT_RANK and CUME_DIST)
SELECT Make,
       Model,
       Year,
       Mileage,
       RANK()         OVER (ORDER BY Mileage)                    AS Mileage_Rank,
       ROUND(PERCENT_RANK() OVER (ORDER BY Mileage)::numeric, 2) AS Percent_Rank,
       ROUND(CUME_DIST()    OVER (ORDER BY Mileage)::numeric, 2) AS Cume_Dist
FROM Vehicles
ORDER BY Mileage;
