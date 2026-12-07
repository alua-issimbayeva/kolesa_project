-- =====================================================================
-- Project. Part 2 — PostgreSQL with JSON format
-- Kolesa Group database | IT3-2301 Alua Issimbayeva, Alina Zhumabek
-- =====================================================================
-- Before running: the folder C:\Users\Public\kolesa_exports must exist
-- (same folder as in Part 1). Run as the postgres user.
-- Each export writes ONE valid JSON document (an array of objects) on
-- a single line, so COPY writes it as one row with no extra escaping.
-- =====================================================================


-- ---------------------------------------------------------------------
-- EXPORT 1 (Alua Issimbayeva) — Advertisements feed for the mobile app
-- Each advertisement becomes a JSON object with nested "vehicle" and
-- "seller" objects. Tables: Advertisements, Vehicles, FuelType, Users.
-- ---------------------------------------------------------------------

-- Step 1. Preview: one JSON object per advertisement
SELECT json_build_object(
           'ad_id',        a.Ad_ID,
           'status',       a.Status,
           'created_date', a.Created_Date,
           'expiry_date',  a.Expiry_Date,
           'vehicle', json_build_object(
                'vehicle_id', v.Vehicle_ID,
                'make',       v.Make,
                'model',      v.Model,
                'year',       v.Year,
                'price',      v.Price,
                'mileage',    v.Mileage,
                'fuel_type',  f.Type_Name),
           'seller', json_build_object(
                'name',  u.Name,
                'phone', u.Phone)
       ) AS ad_json
FROM Advertisements a
JOIN Vehicles v ON v.Vehicle_ID  = a.Vehicle_ID
JOIN FuelType f ON f.FuelType_ID = v.FuelType_ID
JOIN Users u    ON u.User_ID     = v.Seller_ID
ORDER BY a.Ad_ID;

-- Step 2. Export: all advertisements as one JSON array
-- (expected server reply: COPY 1 — one JSON document)
COPY (
    SELECT json_agg(
               json_build_object(
                   'ad_id',        a.Ad_ID,
                   'status',       a.Status,
                   'created_date', a.Created_Date,
                   'expiry_date',  a.Expiry_Date,
                   'vehicle', json_build_object(
                        'vehicle_id', v.Vehicle_ID,
                        'make',       v.Make,
                        'model',      v.Model,
                        'year',       v.Year,
                        'price',      v.Price,
                        'mileage',    v.Mileage,
                        'fuel_type',  f.Type_Name),
                   'seller', json_build_object(
                        'name',  u.Name,
                        'phone', u.Phone)
               ) ORDER BY a.Ad_ID)
    FROM Advertisements a
    JOIN Vehicles v ON v.Vehicle_ID  = a.Vehicle_ID
    JOIN FuelType f ON f.FuelType_ID = v.FuelType_ID
    JOIN Users u    ON u.User_ID     = v.Seller_ID
)
TO 'C:/Users/Public/kolesa_exports/advertisements.json';

-- Step 3. Check: read the file back and parse it as JSON
-- (expected: 3 advertisements)
SELECT jsonb_array_length(
           pg_read_file('C:/Users/Public/kolesa_exports/advertisements.json')::jsonb
       ) AS ads_in_file;


-- ---------------------------------------------------------------------
-- EXPORT 2 (Alina Zhumabek) — Dealership stock for a partner system
-- Each dealership becomes a JSON object with a nested "stock" array of
-- the vehicles it keeps in inventory (empty array if it has none).
-- Tables: Dealerships, Inventory, Vehicles, Manufacturers.
-- ---------------------------------------------------------------------

-- Step 1. Preview: one JSON object per dealership
SELECT json_build_object(
           'dealership_id', d.Dealership_ID,
           'name',          d.Name,
           'location',      d.Location,
           'contact',       d.ContactInfo,
           'total_cars',    COALESCE(SUM(i.Quantity), 0),
           'stock', COALESCE(
                json_agg(json_build_object(
                    'vehicle_id', v.Vehicle_ID,
                    'make',       v.Make,
                    'model',      v.Model,
                    'country',    m.Country,
                    'year',       v.Year,
                    'price',      v.Price,
                    'quantity',   i.Quantity) ORDER BY v.Price)
                FILTER (WHERE i.Inventory_ID IS NOT NULL),
                '[]'::json)
       ) AS dealership_json
FROM Dealerships d
LEFT JOIN Inventory i     ON i.Dealership_ID = d.Dealership_ID
LEFT JOIN Vehicles v      ON v.Vehicle_ID    = i.Vehicle_ID
LEFT JOIN Manufacturers m ON m.Name          = v.Make
GROUP BY d.Dealership_ID, d.Name, d.Location, d.ContactInfo
ORDER BY d.Dealership_ID;

-- Step 2. Export: all dealerships as one JSON array
-- (expected server reply: COPY 1 — one JSON document)
COPY (
    SELECT json_agg(dealer ORDER BY dealer_id)
    FROM (
        SELECT d.Dealership_ID AS dealer_id,
               json_build_object(
                   'dealership_id', d.Dealership_ID,
                   'name',          d.Name,
                   'location',      d.Location,
                   'contact',       d.ContactInfo,
                   'total_cars',    COALESCE(SUM(i.Quantity), 0),
                   'stock', COALESCE(
                        json_agg(json_build_object(
                            'vehicle_id', v.Vehicle_ID,
                            'make',       v.Make,
                            'model',      v.Model,
                            'country',    m.Country,
                            'year',       v.Year,
                            'price',      v.Price,
                            'quantity',   i.Quantity) ORDER BY v.Price)
                        FILTER (WHERE i.Inventory_ID IS NOT NULL),
                        '[]'::json)
               ) AS dealer
        FROM Dealerships d
        LEFT JOIN Inventory i     ON i.Dealership_ID = d.Dealership_ID
        LEFT JOIN Vehicles v      ON v.Vehicle_ID    = i.Vehicle_ID
        LEFT JOIN Manufacturers m ON m.Name          = v.Make
        GROUP BY d.Dealership_ID, d.Name, d.Location, d.ContactInfo
    ) AS t
)
TO 'C:/Users/Public/kolesa_exports/dealership_stock.json';

-- Step 3. Check: read the file back and parse it as JSON
-- (expected: 3 dealerships)
SELECT jsonb_array_length(
           pg_read_file('C:/Users/Public/kolesa_exports/dealership_stock.json')::jsonb
       ) AS dealerships_in_file;
