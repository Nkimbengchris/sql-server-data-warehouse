# Data Dictionary — Gold Layer

The gold layer is the contract analysts and BI tools read. One row per grain,
one definition per metric. Silver and bronze exist to feed it; nobody reports
on them directly.

## gold.dim_customers

Grain: **one row per customer** (CRM master record, enriched from ERP).

| Column | Type | Definition |
|--------|------|------------|
| customer_key | BIGINT | Snapshot-local surrogate key generated in the warehouse. Join fact tables on this. |
| customer_id | INT | CRM natural key (`cst_id`). |
| customer_number | NVARCHAR | CRM customer number (`cst_key`), the join key to ERP. |
| first_name / last_name | NVARCHAR | Trimmed CRM names. |
| country | NVARCHAR | Standardised country from ERP location data (`DE` → Germany, `US`/`USA` → United States, blank → `n/a`). |
| marital_status | NVARCHAR | `Single`, `Married`, or `n/a`. |
| gender | NVARCHAR | `Female`, `Male`, or `n/a`. CRM wins; ERP fills gaps only. |
| birthdate | DATE | From ERP; future dates are nulled in silver as data errors. |
| create_date | DATE | Date the customer record was created in CRM. |

## gold.dim_products

Grain: **one row per current product**. Historical versions (price/cost
changes over time) remain in `silver.crm_prd_info` with start/end dates; gold
exposes only the current version (`prd_end_dt IS NULL`).

| Column | Type | Definition |
|--------|------|------------|
| product_key | BIGINT | Snapshot-local surrogate key generated in the warehouse. |
| product_id | INT | CRM product id of the current version. |
| product_number | NVARCHAR | Product key with the category prefix removed (e.g. `FR-R92B-58`). Sales lines join on this. |
| product_name | NVARCHAR | Product name as in CRM. |
| category_id | NVARCHAR | Category key split from the product key (e.g. `CO_RF`). |
| category / subcategory | NVARCHAR | ERP category hierarchy for the product. |
| maintenance | NVARCHAR | Whether the category requires maintenance (`Yes`/`No`). |
| cost | INT | Current product cost; missing source costs default to 0 in silver. |
| product_line | NVARCHAR | `Mountain`, `Road`, `Touring`, `Other Sales`, or `n/a`. |
| start_date | DATE | Start date of the current product version. |

## gold.fact_sales

Grain: **one row per sales line** (order + product).

| Column | Type | Definition |
|--------|------|------------|
| order_number | NVARCHAR | Source order number. Count distinct values for order count. |
| product_key | BIGINT | Foreign key to `gold.dim_products`. |
| customer_key | BIGINT | Foreign key to `gold.dim_customers`. |
| order_date / shipping_date / due_date | DATE | Converted from `YYYYMMDD` integers in silver; invalid source values are NULL, never guessed. |
| sales_amount | INT | Line revenue. Guaranteed `= quantity * price` by the silver repair rule and the quality gate. |
| quantity | INT | Units on the line. |
| price | INT | Unit price. |

## Layer rules (the short version)

- **Bronze** is a full refresh of six source files.
- **Silver** is where quality is enforced: deduplication, standardised values,
  repaired measures, real dates. If a value is wrong in silver, fix the rule
  in `silver.load_silver`, not the row.
- **Gold** is definitions: dimensions, facts, and the joins between them.
  If two reports disagree, gold is wrong — fix gold.
