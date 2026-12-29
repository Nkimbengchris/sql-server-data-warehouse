# SQL Server Data Warehouse

A medallion data warehouse that consolidates ERP and CRM sales data into one analytics-ready star schema, built with SQL Server and T-SQL. The goal is the one every finance and sales team recognises: two source systems, two versions of the truth, and reporting that needs a single, governed answer.

**Stack:** SQL Server · T-SQL · stored-procedure ETL · dimensional (star-schema) modelling
**Pattern:** Medallion — Bronze (raw) → Silver (cleansed, conformed) → Gold (analytics-ready)

```mermaid
flowchart LR
    A[ERP CSV extracts] --> C[(Bronze<br/>raw, as landed)]
    B[CRM CSV extracts] --> C
    C -->|silver.load_silver<br/>cleanse + conform| D[(Silver<br/>quality-resolved)]
    D -->|gold views<br/>dimensional model| E[(Gold<br/>star schema)]
    E --> F[SQL analytics<br/>customers · products · sales]
```

## Architecture

- **Bronze** — raw ERP and CRM data landed as-is via `bronze.load_bronze`, a stored procedure using `BULK INSERT` with truncate-and-load semantics, batch timing, and `TRY/CATCH` error handling. Bronze is never edited by hand; it is the audit trail.
- **Silver** — `silver.load_silver` full-refreshes cleansed, conformed tables: customers deduplicated to their latest record with standardised status/gender values; products with the category key split out, product-line codes expanded, and version end dates derived from the next version's start; sales lines with real dates converted from `YYYYMMDD` integers and the `sales = quantity * price` identity repaired where the source broke it; ERP ids normalised (`NAS-` prefixes stripped) so they actually join to CRM, countries and genders standardised, future birthdates nulled. The load is idempotent — run it twice, get the same silver.
- **Gold** — a star schema as views: `gold.dim_customers` (CRM master, ERP enrichment, gender fallback), `gold.dim_products` (current product versions only, with ERP category hierarchy), and `gold.fact_sales` (one row per sales line, surrogate keys, governed measures). Views keep definitions in exactly one place; materialise when query volume demands it. See [Documents/data_dictionary.md](Documents/data_dictionary.md).

## Repository structure

```
├── Datasets/
│   ├── source_crm/     # Sample CRM extracts (customers, products, sales)
│   └── source_erp/     # Sample ERP extracts (location, demographics, categories)
├── Documents/
│   └── data_dictionary.md
├── Scripts/
│   ├── init_database.sql          # Database + bronze/silver/gold schemas
│   ├── bronze/                    # Bronze DDL + load procedure
│   ├── silver/                    # Silver DDL + load procedure (cleansing rules)
│   ├── gold/                      # Gold star-schema views
│   └── analytics/                 # Reporting queries on gold
└── Tests/
    └── quality_checks.sql         # Pass/fail quality gate for silver + gold
```

## How to run

Requires SQL Server 2022+ (the analytics queries use `DATETRUNC`).

1. `Scripts/init_database.sql` — create the `DataWarehouse` database and medallion schemas. **Warning:** it drops the database if it exists.
2. `Scripts/bronze/ddl_bronze.sql`, then `Scripts/bronze/proc_load_bronze.sql` — create bronze tables and the load procedure. Point the CSV paths in the procedure at your copy of `Datasets/` (the sample extracts in this repo are small and synthetic, with deliberate dirty rows so the silver rules have something to catch).
3. `EXEC bronze.load_bronze;`
4. `Scripts/silver/ddl_silver.sql`, then `Scripts/silver/proc_load_silver.sql`, then `EXEC silver.load_silver;`
5. `Scripts/gold/ddl_gold.sql` — create the star-schema views.
6. `Tests/quality_checks.sql` — every check should return **PASS** before anyone reports on gold.
7. `Scripts/analytics/analytics_queries.sql` — monthly trend, category and country revenue, top products, customer value segments.

## Project scope

**Data engineering** — consolidate two source systems into a single model; resolve quality issues in silver, not in reports; document the model so business stakeholders and analysts can trust it. Scope is the latest dataset (no historisation in gold; product version history is preserved in silver), stated explicitly rather than discovered later.

**Analytics** — SQL-based reporting on customer behaviour, product performance, and sales trends, built on the gold layer so every metric has one definition.

## Status

Complete end to end: bronze ingestion, silver cleansing with documented rules, gold star schema, a pass/fail quality gate, analytics queries, sample datasets, and a data dictionary. Next steps if this were production: incremental loads instead of full refresh, historised (SCD2) dimensions in gold, and scheduled execution with alerting on quality-gate failures.
