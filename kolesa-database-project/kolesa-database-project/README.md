# Kolesa Group – Transportation Management Database

Team project for the course **Advanced Database Theory** (final exam, Part 1 – Project Defense).

**Team:** Alua Issimbayeva, Alina Zhumabek · **Group:** IT3-2301 · Almaty, 2026

A PostgreSQL database for an online car-sales marketplace (inspired by platforms such as Kolesa.kz). The platform connects people and dealerships who sell cars with people who want to buy them, and supports listings, sales, payments, reviews, advertisements and customer support.

## Database

12 tables in the third normal form:

| Table | Description |
|---|---|
| `Users` | Registered users of the platform (Buyer, Seller, Admin) |
| `Vehicles` | Cars for sale (make, model, year, price, mileage, fuel type, seller) |
| `Manufacturers` | Reference data: car manufacturers and their countries |
| `FuelType` | Reference data: fuel types |
| `Dealerships` | Official dealerships |
| `Inventory` | Stock of vehicles kept by each dealership |
| `Transactions` | Completed sales between a buyer and a seller |
| `Payments` | Payments for the transactions |
| `Payment_Methods` | Reference data: payment methods |
| `Reviews` | User reviews of vehicles (rating 1–5) |
| `Advertisements` | Promotional listings of vehicles |
| `Support_Tickets` | Support requests from users |

Integrity is protected by 12 primary keys, 13 foreign keys, 2 unique constraints, 11 check constraints and 46 NOT NULL attributes.

![ER diagram](docs/er_diagram.png)

## Repository structure

```
kolesa-database-project/
├── README.md
├── docs/
│   └── er_diagram.png
├── report/
│   ├── Kolesa_Final_Report.docx      final report (all parts, title page, contents, references)
│   └── Kolesa_Final_Report.pdf
└── sql/
    ├── part00_database_implementation.sql
    ├── part01_csv_export.sql
    ├── part02_json_export.sql
    ├── part03_window_functions.sql
    ├── part04_window_functions_continuation.sql
    ├── part05_roles.sql
    ├── part06_privileges.sql
    ├── part07_transactions.sql
    ├── part08_indexes.sql
    ├── part09_system_catalogs.sql
    ├── part10_activity_monitoring.sql
    └── part11_backup_recovery.sql
```

## Project parts

| Part | Topic | What was done |
|---|---|---|
| 0 | Database Implementation | Subject area analysis, ER diagram, CREATE TABLE and INSERT scripts, two user groups with access rights, security threats and countermeasures |
| 1 | PostgreSQL with CSV format | Two exports with `COPY … TO` (vehicle catalog, seller sales report), verified in Excel |
| 2 | PostgreSQL with JSON format | Two JSON exports built with `json_build_object()` and `json_agg()` (advertisements feed, dealership stock) |
| 3 | Window functions | 8 queries: aggregate functions with `OVER()`, `PARTITION BY`, `ORDER BY`, ranking functions |
| 4 | Window functions (continuation) | 8 queries: `ROWS` / `RANGE` frames, `LAG`, `LEAD`, `FIRST_VALUE`, `LAST_VALUE`, `NTH_VALUE` |
| 5 | Roles | Two group roles with different properties and two user roles in each group |
| 6 | Privileges | Table privileges for the group roles according to Part 0, checked with `SET ROLE` |
| 7 | Transactions | Car sale and stock transfer as transactions: `COMMIT`, `SAVEPOINT`, `ROLLBACK` after an error |
| 8 | Indexes | Test data (200,000 vehicles, 100,000 sales), 5 queries optimized with B-tree, composite and partial indexes, `EXPLAIN ANALYZE` before and after |
| 9 | System Catalogs and Information Functions | Version, user, database, roles, memberships, privileges, tables, NOT NULL attributes and constraints from the system catalogs |
| 10 | Database Activity Monitoring | `pg_stat_statements` enabled and used to analyze the statistics of the project queries |
| 11 | Backup and Recovery | Backup with pgAdmin (custom format, 3 options), restore into a new database, comparison of the two databases |

## How to run

1. Create a database (the project used the `postgres` database) and run `sql/part00_database_implementation.sql`.
2. Run the other scripts in the order of the parts. Each script contains comments describing every step.
3. Notes:
   - Parts 1–2 write files to `C:\Users\Public\kolesa_exports` (create the folder first; `COPY … TO` is executed by the server, so run them as a superuser).
   - Parts 5–6 create server-level roles, so they can be run only once (the end of `part05_roles.sql` contains commented `DROP ROLE` statements).
   - Part 8 adds generated test data to the main tables; Parts 9–11 work with this larger database.
   - Part 10 requires adding `pg_stat_statements` to `shared_preload_libraries` and restarting the PostgreSQL service.
   - Part 11 is done in pgAdmin 4 (Backup / Restore dialogs); the script contains the SQL used before and after them.

## Tools

PostgreSQL 18.6 (Windows), DBeaver, pgAdmin 4, Microsoft Excel.
