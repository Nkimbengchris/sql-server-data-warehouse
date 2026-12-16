# SQL Server Data Warehouse

A data warehousing and analytics project built with SQL Server, using ETL processes, data modelling, and SQL-based analytics to turn ERP and CRM sales data into actionable insights.

## Architecture

Medallion architecture with three layers:

- **Bronze** — raw data imported from source systems (ERP and CRM CSV files), loaded with stored procedures such as `bronze.proc_load_bronze`
- **Silver** — cleansed and conformed data, with data-quality issues resolved before analysis
- **Gold** — analytics-ready, user-friendly data model for reporting and analytical queries

## Tech stack

SQL Server · T-SQL · ETL · dimensional / star-schema data modelling

## Repository structure

- `Datasets/` — source data files
- `Documents/` — project documentation
- `Scripts/` — SQL scripts for building and loading the warehouse
- `Tests/` — data-quality checks

## How to run

1. Create the warehouse database in SQL Server.
2. Run the SQL scripts in `Scripts/` in layer order (bronze, silver, gold), including the bronze load procedure.
3. Run the checks in `Tests/` to validate data quality.

## Project scope

### Building the data warehouse (data engineering)

**Objective:** develop a modern data warehouse using SQL Server to consolidate sales data, enabling analytical reporting and informed decision-making.

- **Data sources:** import data from two source systems (ERP and CRM) provided as CSV files
- **Data quality:** cleanse and resolve data-quality issues prior to analysis
- **Integration:** combine both sources into a single, user-friendly data model designed for analytical queries
- **Scope:** focus on the latest dataset only; historization of data is not required
- **Documentation:** provide clear documentation of the data model to support business stakeholders and analytics teams

### BI: analytics & reporting (data analysis)

**Objective:** develop SQL-based analytics to deliver detailed insights into:

- **Customer behavior**
- **Product performance**
- **Sales trends**

These insights support stakeholders with key business metrics for strategic decision-making.
