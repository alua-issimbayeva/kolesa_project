-- =====================================================================
-- Project. Part 5 — Roles
-- Kolesa Group database | IT3-2301 Alua Issimbayeva, Alina Zhumabek
-- Run as the postgres superuser.
-- The two group roles are the user groups described in Part 0 (Task 4):
-- Registered Users and Dealership Managers.
-- =====================================================================


-- =====================================================================
-- TASK 1. Group roles with different properties
-- =====================================================================

-- 1.1 Group role for registered users (buyers and sellers)
-- Many people use the platform, so the connection limit is high, but
-- they get no extra rights: they cannot create databases or roles.
CREATE ROLE kolesa_registered_users WITH
    NOLOGIN
    NOSUPERUSER
    NOCREATEDB
    NOCREATEROLE
    INHERIT
    NOREPLICATION
    CONNECTION LIMIT 100;

-- 1.2 Group role for dealership managers (staff)
-- Few staff members, so the connection limit is low; managers may
-- create databases (e.g. for reports), and the role expires at the
-- end of the contract period.
CREATE ROLE kolesa_dealership_managers WITH
    NOLOGIN
    NOSUPERUSER
    CREATEDB
    NOCREATEROLE
    INHERIT
    NOREPLICATION
    CONNECTION LIMIT 10
    VALID UNTIL '2027-12-31';

-- 1.3 Check the properties of the group roles
SELECT rolname         AS role_name,
       rolcanlogin     AS can_login,
       rolsuper        AS superuser,
       rolcreatedb     AS create_db,
       rolcreaterole   AS create_role,
       rolinherit      AS inherit,
       rolconnlimit    AS connection_limit,
       rolvaliduntil   AS valid_until
FROM pg_roles
WHERE rolname IN ('kolesa_registered_users', 'kolesa_dealership_managers')
ORDER BY rolname;


-- =====================================================================
-- TASK 2. User roles as members of the group roles
-- =====================================================================

-- 2.1 Members of kolesa_registered_users
-- (membership is given in CREATE ROLE with the IN ROLE clause)
CREATE ROLE dana_serik WITH
    LOGIN
    PASSWORD 'Dana_2026!'
    CONNECTION LIMIT 2
    IN ROLE kolesa_registered_users;

CREATE ROLE arman_bekov WITH
    LOGIN
    PASSWORD 'Arman_2026!'
    CONNECTION LIMIT 3
    VALID UNTIL '2026-12-31'
    IN ROLE kolesa_registered_users;

-- 2.2 Members of kolesa_dealership_managers
-- (roles are created first, then added to the group with GRANT)
CREATE ROLE almaty_manager WITH
    LOGIN
    PASSWORD 'Almaty_2026!'
    CONNECTION LIMIT 5;

CREATE ROLE astana_manager WITH
    LOGIN
    PASSWORD 'Astana_2026!'
    CONNECTION LIMIT 5
    VALID UNTIL '2027-06-30';

GRANT kolesa_dealership_managers TO almaty_manager;
GRANT kolesa_dealership_managers TO astana_manager;

-- 2.3 Check the properties of the user roles
SELECT rolname         AS role_name,
       rolcanlogin     AS can_login,
       rolcreatedb     AS create_db,
       rolinherit      AS inherit,
       rolconnlimit    AS connection_limit,
       rolvaliduntil   AS valid_until
FROM pg_roles
WHERE rolname IN ('dana_serik', 'arman_bekov', 'almaty_manager', 'astana_manager')
ORDER BY rolname;

-- 2.4 Check which user roles are members of which group roles
SELECT g.rolname       AS group_role,
       u.rolname       AS member_role,
       u.rolcanlogin   AS member_can_login
FROM pg_auth_members m
JOIN pg_roles g ON g.oid = m.roleid
JOIN pg_roles u ON u.oid = m.member
WHERE g.rolname IN ('kolesa_registered_users', 'kolesa_dealership_managers')
ORDER BY group_role, member_role;


-- ---------------------------------------------------------------------
-- Only if you need to run this script again (roles already exist):
-- DROP ROLE IF EXISTS dana_serik, arman_bekov, almaty_manager, astana_manager;
-- DROP ROLE IF EXISTS kolesa_registered_users, kolesa_dealership_managers;
-- ---------------------------------------------------------------------
