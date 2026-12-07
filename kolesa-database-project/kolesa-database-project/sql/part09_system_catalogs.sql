-- =====================================================================
-- Project. Part 9 — System Catalogs and Information Functions
-- Kolesa Group database | IT3-2301 Alua Issimbayeva, Alina Zhumabek
-- Run as the postgres user. Run every query separately.
-- =====================================================================


-- Task 1. Current PostgreSQL version
SELECT version();

SHOW server_version;


-- Task 2. Name of the current user
SELECT current_user, session_user;


-- Task 3. Name of the current database
SELECT current_database()                                  AS database_name,
       pg_size_pretty(pg_database_size(current_database())) AS database_size;


-- Task 4. Roles created in Part 5 and their properties
SELECT rolname                                   AS role_name,
       CASE WHEN rolcanlogin THEN 'user role'
            ELSE 'group role' END                AS role_type,
       rolcanlogin                               AS can_login,
       rolsuper                                  AS superuser,
       rolinherit                                AS inherit,
       rolcreatedb                               AS create_db,
       rolcreaterole                             AS create_role,
       rolreplication                            AS replication,
       rolconnlimit                              AS connection_limit,
       rolvaliduntil                             AS valid_until
FROM pg_roles
WHERE rolname IN ('kolesa_registered_users', 'kolesa_dealership_managers',
                  'dana_serik', 'arman_bekov', 'almaty_manager', 'astana_manager')
ORDER BY rolcanlogin, rolname;


-- Task 5. Role memberships and privileges of these roles
-- (a) which user role is a member of which group role
SELECT g.rolname         AS group_role,
       u.rolname         AS member_role,
       m.admin_option    AS can_add_members,
       gr.rolname        AS granted_by
FROM pg_auth_members m
JOIN pg_roles g  ON g.oid  = m.roleid
JOIN pg_roles u  ON u.oid  = m.member
JOIN pg_roles gr ON gr.oid = m.grantor
WHERE g.rolname IN ('kolesa_registered_users', 'kolesa_dealership_managers')
ORDER BY group_role, member_role;

-- (b) privileges granted to the group roles on the project tables
SELECT grantee,
       table_name,
       STRING_AGG(privilege_type, ', ' ORDER BY privilege_type) AS privileges,
       CASE WHEN COUNT(*) = 4 THEN 'read-write' ELSE 'read-only' END AS access
FROM information_schema.role_table_grants
WHERE grantee IN ('kolesa_registered_users', 'kolesa_dealership_managers')
GROUP BY grantee, table_name
ORDER BY grantee, access DESC, table_name;

-- (c) privileges that every role really has (directly or through its group)
SELECT r.rolname                                                     AS role_name,
       has_schema_privilege(r.rolname, 'public', 'USAGE')            AS schema_usage,
       COUNT(*) FILTER (WHERE has_table_privilege(r.rolname, t.table_name, 'SELECT')) AS tables_select,
       COUNT(*) FILTER (WHERE has_table_privilege(r.rolname, t.table_name, 'INSERT')) AS tables_insert,
       COUNT(*) FILTER (WHERE has_table_privilege(r.rolname, t.table_name, 'UPDATE')) AS tables_update,
       COUNT(*) FILTER (WHERE has_table_privilege(r.rolname, t.table_name, 'DELETE')) AS tables_delete
FROM pg_roles r
CROSS JOIN information_schema.tables t
WHERE r.rolname IN ('kolesa_registered_users', 'kolesa_dealership_managers',
                    'dana_serik', 'arman_bekov', 'almaty_manager', 'astana_manager')
  AND t.table_schema = 'public'
  AND t.table_name IN ('users', 'vehicles', 'fueltype', 'manufacturers', 'dealerships',
                       'inventory', 'transactions', 'payments', 'payment_methods',
                       'reviews', 'advertisements', 'support_tickets')
GROUP BY r.rolname, r.rolcanlogin
ORDER BY r.rolcanlogin, r.rolname;


-- Task 6. Tables of the project database
SELECT t.table_name,
       c.reltuples::bigint                         AS approx_rows,
       pg_size_pretty(pg_total_relation_size(c.oid)) AS total_size,
       (SELECT COUNT(*) FROM information_schema.columns col
        WHERE col.table_schema = 'public' AND col.table_name = t.table_name) AS columns
FROM information_schema.tables t
JOIN pg_class c     ON c.relname = t.table_name
JOIN pg_namespace n ON n.oid = c.relnamespace AND n.nspname = t.table_schema
WHERE t.table_schema = 'public'
  AND t.table_type = 'BASE TABLE'
  AND t.table_name IN ('users', 'vehicles', 'fueltype', 'manufacturers', 'dealerships',
                       'inventory', 'transactions', 'payments', 'payment_methods',
                       'reviews', 'advertisements', 'support_tickets')
ORDER BY t.table_name;


-- Task 7. Attributes with the NOT NULL constraint
SELECT table_name,
       column_name,
       data_type,
       CASE WHEN column_name IN (SELECT kcu.column_name
                                 FROM information_schema.table_constraints tc
                                 JOIN information_schema.key_column_usage kcu
                                   ON kcu.constraint_name = tc.constraint_name
                                  AND kcu.table_name = tc.table_name
                                 WHERE tc.constraint_type = 'PRIMARY KEY'
                                   AND tc.table_name = c.table_name)
            THEN 'yes' ELSE 'no' END AS is_primary_key
FROM information_schema.columns c
WHERE table_schema = 'public'
  AND is_nullable = 'NO'
  AND table_name IN ('users', 'vehicles', 'fueltype', 'manufacturers', 'dealerships',
                     'inventory', 'transactions', 'payments', 'payment_methods',
                     'reviews', 'advertisements', 'support_tickets')
ORDER BY table_name, ordinal_position;


-- Task 8. Other constraints on the project tables
-- (a) number of constraints of every type
SELECT CASE contype WHEN 'p' THEN 'PRIMARY KEY'
                    WHEN 'f' THEN 'FOREIGN KEY'
                    WHEN 'u' THEN 'UNIQUE'
                    WHEN 'c' THEN 'CHECK' END AS constraint_type,
       COUNT(*)                                AS number_of_constraints
FROM pg_constraint
WHERE connamespace = 'public'::regnamespace
  AND contype IN ('p', 'f', 'u', 'c')
  AND conrelid::regclass::text IN ('users', 'vehicles', 'fueltype', 'manufacturers', 'dealerships',
                                   'inventory', 'transactions', 'payments', 'payment_methods',
                                   'reviews', 'advertisements', 'support_tickets')
GROUP BY contype
ORDER BY number_of_constraints DESC;

-- (b) list of all constraints with their definitions
SELECT conrelid::regclass                      AS table_name,
       conname                                 AS constraint_name,
       CASE contype WHEN 'p' THEN 'PRIMARY KEY'
                    WHEN 'f' THEN 'FOREIGN KEY'
                    WHEN 'u' THEN 'UNIQUE'
                    WHEN 'c' THEN 'CHECK' END  AS constraint_type,
       pg_get_constraintdef(oid)               AS definition
FROM pg_constraint
WHERE connamespace = 'public'::regnamespace
  AND contype IN ('p', 'f', 'u', 'c')
  AND conrelid::regclass::text IN ('users', 'vehicles', 'fueltype', 'manufacturers', 'dealerships',
                                   'inventory', 'transactions', 'payments', 'payment_methods',
                                   'reviews', 'advertisements', 'support_tickets')
ORDER BY constraint_type, conrelid::regclass::text, constraint_name;
