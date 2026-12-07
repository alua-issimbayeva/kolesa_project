-- =====================================================================
-- Project. Part 7 — Transactions
-- Kolesa Group database | IT3-2301 Alua Issimbayeva, Alina Zhumabek
-- Run as the postgres user. In DBeaver select ONE transaction block
-- (from BEGIN to COMMIT/ROLLBACK) and run it as a script (Alt+X).
-- =====================================================================


-- =====================================================================
-- TASK 1 (Alua Issimbayeva) — Selling a car
-- A sale changes four tables: Transactions, Payments, Inventory and
-- Advertisements. Either all four changes happen, or none of them.
-- =====================================================================

-- Transaction 1. Sale of the Toyota RAV4 (COMMIT)
-- Before: state of the tables that will change
SELECT v.Vehicle_ID, v.Make, v.Model, v.Price,
       i.Quantity AS Stock,
       a.Status   AS Ad_Status,
       (SELECT COUNT(*) FROM Transactions t WHERE t.Vehicle_ID = v.Vehicle_ID) AS Times_Sold
FROM Vehicles v
LEFT JOIN Inventory i      ON i.Vehicle_ID = v.Vehicle_ID
LEFT JOIN Advertisements a ON a.Vehicle_ID = v.Vehicle_ID
WHERE v.Vehicle_ID = 5;

BEGIN;

-- 1) record the sale: buyer Aigerim Nurlan (5) buys from Arman Bekov (2)
INSERT INTO Transactions (Transaction_ID, Buyer_ID, Seller_ID, Vehicle_ID, Sale_Price, Date)
VALUES (4, 5, 2, 5, 27500.00, CURRENT_DATE);

-- 2) record the payment for this sale (Kaspi QR)
INSERT INTO Payments (Payment_ID, Transaction_ID, Method_ID, Amount, Status)
VALUES (4, 4, 4, 27500.00, 'Completed');

-- 3) one car leaves the stock of Astana Motors
UPDATE Inventory
SET Quantity = Quantity - 1
WHERE Dealership_ID = 2 AND Vehicle_ID = 5;

-- 4) the car is sold, so its advertisement is closed
UPDATE Advertisements
SET Status = 'Expired', Expiry_Date = CURRENT_DATE
WHERE Vehicle_ID = 5 AND Status = 'Active';

COMMIT;

-- After: all four changes are saved together
SELECT t.Transaction_ID, t.Sale_Price, p.Payment_ID, p.Amount, p.Status AS Payment_Status,
       i.Quantity AS Stock_Left, a.Status AS Ad_Status
FROM Transactions t
JOIN Payments p       ON p.Transaction_ID = t.Transaction_ID
JOIN Inventory i      ON i.Vehicle_ID     = t.Vehicle_ID
JOIN Advertisements a ON a.Vehicle_ID     = t.Vehicle_ID
WHERE t.Transaction_ID = 4;


-- Transaction 2. Sale of the Chevrolet Nexia with a SAVEPOINT
-- The buyer's card payment is declined, so only the payment step is
-- undone (ROLLBACK TO SAVEPOINT) and the buyer pays in cash instead.
BEGIN;

-- 1) record the sale: buyer Dana Serik (3) buys from Yerlan Tulegenov (4)
INSERT INTO Transactions (Transaction_ID, Buyer_ID, Seller_ID, Vehicle_ID, Sale_Price, Date)
VALUES (5, 3, 4, 4, 6300.00, CURRENT_DATE);

-- 2) one car leaves the stock of Kolesa Auto Almaty
UPDATE Inventory
SET Quantity = Quantity - 1
WHERE Dealership_ID = 1 AND Vehicle_ID = 4;

SAVEPOINT before_payment;

-- 3) first attempt: payment by credit card is declined
INSERT INTO Payments (Payment_ID, Transaction_ID, Method_ID, Amount, Status)
VALUES (5, 5, 2, 6300.00, 'Failed');

-- the failed attempt is undone; the sale and the stock change are kept
ROLLBACK TO SAVEPOINT before_payment;

-- 4) second attempt: the buyer pays in cash
INSERT INTO Payments (Payment_ID, Transaction_ID, Method_ID, Amount, Status)
VALUES (5, 5, 1, 6300.00, 'Completed');

COMMIT;

-- After: the sale is saved with the cash payment only
SELECT t.Transaction_ID, t.Sale_Price, pm.Method_Name, p.Status AS Payment_Status,
       i.Quantity AS Stock_Left
FROM Transactions t
JOIN Payments p         ON p.Transaction_ID = t.Transaction_ID
JOIN Payment_Methods pm ON pm.Method_ID     = p.Method_ID
JOIN Inventory i        ON i.Vehicle_ID     = t.Vehicle_ID AND i.Dealership_ID = 1
WHERE t.Transaction_ID = 5;


-- =====================================================================
-- TASK 2 (Alina Zhumabek) — Moving cars between dealerships
-- A transfer decreases the stock of one dealership and increases the
-- stock of another. Both changes must happen together, otherwise cars
-- would disappear or appear twice.
-- =====================================================================

-- Transaction 3. Transfer of 1 Chevrolet Nexia from Kolesa Auto Almaty
-- to Mercur Auto (COMMIT)
-- Before
SELECT d.Name AS Dealership, v.Make || ' ' || v.Model AS Vehicle, i.Quantity
FROM Inventory i
JOIN Dealerships d ON d.Dealership_ID = i.Dealership_ID
JOIN Vehicles v    ON v.Vehicle_ID    = i.Vehicle_ID
ORDER BY i.Inventory_ID;

BEGIN;

-- 1) the car leaves Kolesa Auto Almaty
UPDATE Inventory
SET Quantity = Quantity - 1
WHERE Dealership_ID = 1 AND Vehicle_ID = 4;

-- 2) the car arrives at Mercur Auto (it had no stock before)
INSERT INTO Inventory (Inventory_ID, Dealership_ID, Vehicle_ID, Quantity)
VALUES (4, 3, 4, 1);

COMMIT;

-- After
SELECT d.Name AS Dealership, v.Make || ' ' || v.Model AS Vehicle, i.Quantity
FROM Inventory i
JOIN Dealerships d ON d.Dealership_ID = i.Dealership_ID
JOIN Vehicles v    ON v.Vehicle_ID    = i.Vehicle_ID
ORDER BY i.Inventory_ID;


-- Transaction 4. Wrong transfer of 3 Hyundai Elantra from Kolesa Auto
-- Almaty to Astana Motors — only 1 is in stock, so it fails (ROLLBACK)
BEGIN;

-- 1) the cars arrive at Astana Motors (this step works)
INSERT INTO Inventory (Inventory_ID, Dealership_ID, Vehicle_ID, Quantity)
VALUES (5, 2, 2, 3);

-- 2) the cars leave Kolesa Auto Almaty: 1 - 3 = -2 breaks CHECK (Quantity >= 0)
UPDATE Inventory
SET Quantity = Quantity - 3
WHERE Dealership_ID = 1 AND Vehicle_ID = 2;
-- expected: ERROR: new row for relation "inventory" violates check constraint

-- 3) any further command is rejected while the transaction is aborted
SELECT * FROM Inventory;
-- expected: ERROR: current transaction is aborted, commands ignored until end of transaction block

ROLLBACK;

-- After: nothing was saved — no row 5 at Astana Motors, Elantra stock is still 1
SELECT * FROM Inventory ORDER BY Inventory_ID;
