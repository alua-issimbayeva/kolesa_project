-- =====================================================================
-- Project. Part 6 — Privileges
-- Kolesa Group database | IT3-2301 Alua Issimbayeva, Alina Zhumabek
-- Based on Part 0 (Task 4, access table) and Part 5 (roles).
-- Run as the postgres superuser, connected to the Kolesa database.
-- In DBeaver run the statements ONE BY ONE (Ctrl+Enter), because the
-- "permission denied" checks in Task 2 are expected errors.
-- read-write = SELECT, INSERT, UPDATE, DELETE;  read-only = SELECT
-- =====================================================================


-- =====================================================================
-- TASK 1. Granting privileges to the roles from Part 5
-- =====================================================================

-- 1.1 Both groups may use the objects of the public schema
GRANT USAGE ON SCHEMA public TO kolesa_registered_users, kolesa_dealership_managers;

-- 1.2 Registered Users: read-write on their own data
GRANT SELECT, INSERT, UPDATE, DELETE
    ON Users, Vehicles, Advertisements, Reviews,
       Transactions, Payments, Support_Tickets
    TO kolesa_registered_users;

-- 1.3 Registered Users: read-only on reference and dealership data
GRANT SELECT
    ON Manufacturers, FuelType, Payment_Methods, Dealerships, Inventory
    TO kolesa_registered_users;

-- 1.4 Dealership Managers: read-write on catalog and operational data
GRANT SELECT, INSERT, UPDATE, DELETE
    ON Dealerships, Inventory, Vehicles, Manufacturers, FuelType,
       Advertisements, Transactions, Payments, Support_Tickets
    TO kolesa_dealership_managers;

-- 1.5 Dealership Managers: read-only on customers' profiles and reviews
GRANT SELECT
    ON Users, Reviews, Payment_Methods
    TO kolesa_dealership_managers;

-- 1.6 Check: privileges of both groups on every table
SELECT table_name,
       CASE WHEN has_table_privilege('kolesa_registered_users', table_name, 'INSERT')
            THEN 'read-write'
            WHEN has_table_privilege('kolesa_registered_users', table_name, 'SELECT')
            THEN 'read-only' ELSE 'no access' END      AS registered_users,
       CASE WHEN has_table_privilege('kolesa_dealership_managers', table_name, 'INSERT')
            THEN 'read-write'
            WHEN has_table_privilege('kolesa_dealership_managers', table_name, 'SELECT')
            THEN 'read-only' ELSE 'no access' END      AS dealership_managers
FROM information_schema.tables
WHERE table_schema = 'public'
  AND table_type = 'BASE TABLE'
ORDER BY table_name;

-- 1.7 Check: privileges in detail (list of granted privileges per table)
SELECT grantee,
       table_name,
       STRING_AGG(privilege_type, ', ' ORDER BY privilege_type) AS privileges
FROM information_schema.role_table_grants
WHERE grantee IN ('kolesa_registered_users', 'kolesa_dealership_managers')
GROUP BY grantee, table_name
ORDER BY grantee, table_name;


-- =====================================================================
-- TASK 2. Checking the privileges with SET ROLE
-- =====================================================================

-- ---------------------------------------------------------------------
-- 2.1 Registered user dana_serik (member of kolesa_registered_users)
-- ---------------------------------------------------------------------
SET ROLE dana_serik;

SELECT current_user, session_user;

-- allowed: read-only table
SELECT Dealership_ID, Name, Location FROM Dealerships;

-- allowed: read-write table (the buyer leaves a review)
INSERT INTO Reviews (Review_ID, User_ID, Vehicle_ID, Rating, Comment)
VALUES (4, 3, 5, 4, 'Economical hybrid, recommend.');

SELECT * FROM Reviews WHERE Review_ID = 4;

-- allowed: read-write table (the buyer deletes the test review)
DELETE FROM Reviews WHERE Review_ID = 4;

-- denied: Dealerships is read-only for registered users
UPDATE Dealerships SET ContactInfo = '+7 700 000 00 00' WHERE Dealership_ID = 1;
-- expected: ERROR: permission denied for table dealerships

-- denied: Manufacturers is read-only for registered users
INSERT INTO Manufacturers (Manufacturer_ID, Name, Country) VALUES (5, 'Kia', 'South Korea');
-- expected: ERROR: permission denied for table manufacturers

RESET ROLE;


-- ---------------------------------------------------------------------
-- 2.2 Dealership manager almaty_manager (member of kolesa_dealership_managers)
-- ---------------------------------------------------------------------
SET ROLE almaty_manager;

SELECT current_user, session_user;

-- allowed: read-write table (a new car arrives at Kolesa Auto Almaty)
UPDATE Inventory SET Quantity = Quantity + 1 WHERE Inventory_ID = 1;

SELECT * FROM Inventory WHERE Inventory_ID = 1;

-- allowed: read-write table (return the value back)
UPDATE Inventory SET Quantity = Quantity - 1 WHERE Inventory_ID = 1;

-- allowed: read-write reference table
INSERT INTO Manufacturers (Manufacturer_ID, Name, Country) VALUES (5, 'Kia', 'South Korea');
DELETE FROM Manufacturers WHERE Manufacturer_ID = 5;

-- allowed: read-only table
SELECT User_ID, Name, Role FROM Users;

-- denied: managers cannot edit customers' profiles
UPDATE Users SET Phone = '+77000000000' WHERE User_ID = 3;
-- expected: ERROR: permission denied for table users

-- denied: managers cannot delete customers' reviews
DELETE FROM Reviews WHERE Review_ID = 1;
-- expected: ERROR: permission denied for table reviews

RESET ROLE;


-- ---------------------------------------------------------------------
-- 2.3 Second members of the groups get the same privileges
-- ---------------------------------------------------------------------
SET ROLE astana_manager;
SELECT current_user, COUNT(*) AS inventory_rows FROM Inventory;   -- allowed
RESET ROLE;

SET ROLE arman_bekov;
SELECT current_user, COUNT(*) AS my_vehicles FROM Vehicles WHERE Seller_ID = 2;  -- allowed
DELETE FROM Inventory WHERE Inventory_ID = 3;                     -- denied
-- expected: ERROR: permission denied for table inventory
RESET ROLE;

SELECT current_user;   -- back to postgres
