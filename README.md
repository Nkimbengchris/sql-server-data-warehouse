# SQL Server Data Warehouse

A medallion data warehouse that consolidates ERP and CRM sales data into one analytics-ready model, built with SQL Server and T-SQL. The goal is the one every finance and sales team recognises: two source systems, two versions of the truth, and reporting that needs a single, governed answer.

**Stack:** SQL Server · T-SQL · stored-procedure ETL · dimensional (star-schema) modelling
**Pattern:** Medallion — Bronze (raw) → Silver (cleansed, conformed) → Gold (analytics-ready)

```mermaid
flowchart LR
    A[ERP CSV extracts] --> C[(Bronze<br/>raw, as landed)]
    B[CRM CSV extracts] --> C
    C -->|cleanse + conform| D[(Silver<br/>quality-resolved)]
    D -->|dimensional model| E[(Gold<br/>star schema)]
    E --> F[SQL analytics<br/>customers · products · sales]
```

## Architecture

- **Bronze** — raw ERP and CRM data landed as-is via `bronze.load_bronze`, a stored procedure using `BULK INSERT` with truncate-and-load semantics, batch timing, and `TRY/CATCH` error handling. Bronze is never edited by hand; it is the audit trail.
- **Silver** — cleansed and conformed entities: deduplication, standardised codes and dates, and data-quality issues resolved before anything reaches reporting.
- **Gold** — a user-friendly star schema (facts and dimensions) designed for analytical queries on customer behaviour, product performance, and sales trends.

## Repository structure

```
├── Datasets/     # Source ERP / CRM extracts
├── Documents/    # Data model documentation for stakeholders
├── Scripts/
│   ├── init_database.sql        # Database + schema initialisation
│   └── bronze/                  # Bronze DDL and load procedure
└── Tests/        # Data-quality checks
```

## How to run

1. Run `Scripts/init_database.sql` to create the warehouse database and medallion schemas.
2. Run the bronze DDL in `Scripts/bronze/ddl_bronze.sql`.
3. Load source data with `EXEC bronze.load_bronze;` (adjust the CSV paths to your environment).
4. Run the quality checks in `Tests/` to validate each layer before querying gold.

## Project scope

**Data engineering** — consolidate two source systems into a single model; resolve quality issues in silver, not in reports; document the model so business stakeholders and analysts can trust it. Scope is the latest dataset (no historisation), stated explicitly rather than discovered later.

**Analytics** — SQL-based reporting on customer behaviour, product performance, and sales trends, built on the gold layer so every metric has one definition.

## Status

Bronze ingestion layer is implemented and runnable in this repository. Silver cleansing models, the gold star schema, and the test suite are the active build-out — the architecture above is the contract they are being built against.
