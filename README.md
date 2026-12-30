# Reconciling sales across CRM and ERP

[![Run checks](https://github.com/Nkimbengchris/sql-server-data-warehouse/actions/workflows/fixtures.yml/badge.svg)](https://github.com/Nkimbengchris/sql-server-data-warehouse/actions/workflows/fixtures.yml)

**Why does the monthly report show 15,401 when the warehouse shows 16,601?** One order has an invalid date. It belongs in the total, but placing it in a month would invent a transaction date.

| Step | Amount | Explanation |
|---|---:|---|
| Reported source amounts | 16,565 | One sales amount is missing. |
| Reconstructed line | +36 | Order SO43701 contains four units priced at 9. |
| All 11 sales lines | **16,601** | Includes order SO43702 with an invalid date. |
| Undated amount | −1,200 | Retained in the fact table and reported separately. |
| Monthly revenue | **15,401** | Only dated sales contribute to the monthly trend. |

[Source lines](Datasets/source_crm/sales_details.csv) · [Cleansing rules](Scripts/silver/proc_load_silver.sql) · [Star schema](Scripts/gold/ddl_gold.sql) · [Exact assertions](Tests/sample_totals.sql)

## Verify the example

Run `python3 Tests/check_sample.py` with Python 3.10 or later. This independent check reads all six CSV files, checks ERP coverage and computes the expected totals. The SQL tests below verify the actual views in SQL Server.

```mermaid
flowchart TD
  A["Six CRM and ERP files to SQL Server Bronze"] --> B["Clean and reload Silver tables"]
  B --> C["gold.dim_customers"]
  B --> D["Silver sales lines"]
  B --> E["gold.dim_products"]
  C --> F["gold.fact_sales view at line level"]
  D --> F
  E --> F
  F --> G["Monthly trend 15,401"]
  F --> H["Undated sales 1,200"]
```

Gold contains three views. The sales view left joins the customer and current product dimensions to each Silver sales line. The two report totals reconcile to 16,601. The [sample assertions](Tests/sample_totals.sql) check both the join results and the date split.

## Run on SQL Server 2022

Use an isolated demo database. Setup creates missing objects. **The refresh procedures truncate and reload their own tables.** Run each procedure outside another transaction. Each layer commits independently and rolls back on an error.

1. Run [database setup](Scripts/init_database.sql). Select `DataWarehouse` for subsequent scripts.
2. Run the [Bronze DDL](Scripts/bronze/ddl_bronze.sql). In the [Bronze loader](Scripts/bronze/proc_load_bronze.sql), set the six file paths to a directory readable by the SQL Server service. Use the supplied LF line endings. Install the procedure and run `EXEC bronze.load_bronze;`.
3. Install [Silver tables](Scripts/silver/ddl_silver.sql) and [the Silver procedure](Scripts/silver/proc_load_silver.sql), then run `EXEC silver.load_silver;`.
4. Create the [Gold views](Scripts/gold/ddl_gold.sql). Run [quality checks](Tests/quality_checks.sql) and [sample assertions](Tests/sample_totals.sql) before using the [reporting queries](Scripts/analytics/analytics_queries.sql). For automation, run with sqlcmd’s `-b` flag so an exception fails the job.

## Modeling decisions

CRM owns the customer record. The latest valid customer row wins, while ERP supplies location and demographic attributes. Product history stays in Silver. Gold uses the current version, so a historical sale is classified under today's category. Snapshot-local row numbers can change across refreshes. Do not persist them as cross-run identifiers.

This fixture uses integer prices, positive quantities and no refunds. A nonzero unit price takes precedence by magnitude. A missing price can be inferred only when the amount divides evenly by quantity. A source with returns or fractional currency would need separate rules and decimal amounts.

[Column definitions](Documents/data_dictionary.md) · [Six source files](Datasets)
