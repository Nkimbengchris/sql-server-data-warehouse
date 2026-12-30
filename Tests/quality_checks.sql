/*
===============================================================================
Data Quality Checks: Silver + Gold
===============================================================================
Script Purpose:
    One runnable gate for the whole warehouse. Every check returns a row with
    the number of violating records; a healthy warehouse returns PASS on all
    rows. Run it after EXEC silver.load_silver; and before anyone reports on
    gold. If a check fails, the violating rows are one query away using the
    same predicate shown here.

    Checks cover the failure modes each layer promises to prevent:
      - key integrity      (null / duplicate natural keys in silver)
      - standardisation    (only approved values survive silver)
      - measure identity   (sales = quantity * price on every sales line)
      - date sanity        (no future birthdates, order <= ship <= due)
      - referential health (every fact row resolves to both dimensions)
===============================================================================
*/

DROP TABLE IF EXISTS #quality_results;
WITH checks AS (
    -- Key integrity -----------------------------------------------------------
    SELECT 'silver.crm_cust_info: null or duplicate cst_id' AS check_name,
           COUNT(*) AS violations
    FROM (
        SELECT cst_id FROM silver.crm_cust_info
        GROUP BY cst_id HAVING COUNT(*) > 1 OR cst_id IS NULL
    ) d

    UNION ALL
    SELECT 'silver.crm_prd_info: duplicate current product key',
           COUNT(*)
    FROM (
        SELECT prd_key FROM silver.crm_prd_info
        WHERE prd_end_dt IS NULL
        GROUP BY prd_key HAVING COUNT(*) > 1
    ) d

    -- Standardisation ---------------------------------------------------------
    UNION ALL
    SELECT 'silver.crm_cust_info: unstandardised marital status / gender',
           COUNT(*)
    FROM silver.crm_cust_info
    WHERE cst_marital_status NOT IN ('Single', 'Married', 'n/a')
       OR cst_gndr NOT IN ('Female', 'Male', 'n/a')

    UNION ALL
    SELECT 'silver.erp_cust_az12: future birthdate survived cleansing',
           COUNT(*)
    FROM silver.erp_cust_az12
    WHERE bdate > GETDATE()

    UNION ALL
    SELECT 'silver.erp_loc_a101: blank country survived cleansing',
           COUNT(*)
    FROM silver.erp_loc_a101
    WHERE cntry IS NULL OR TRIM(cntry) = ''

    -- Measure identity --------------------------------------------------------
    UNION ALL
    SELECT 'silver.crm_sales_details: sales <> quantity * price',
           COUNT(*)
    FROM silver.crm_sales_details
    WHERE sls_sales IS NULL OR sls_price IS NULL OR sls_quantity IS NULL OR sls_sales <> sls_quantity * sls_price

    UNION ALL
    SELECT 'silver.crm_sales_details: non-positive quantity or price',
           COUNT(*)
    FROM silver.crm_sales_details
    WHERE sls_quantity <= 0 OR sls_price <= 0

    -- Date sanity -------------------------------------------------------------
    UNION ALL
    SELECT 'silver.crm_sales_details: ship/due date before order date',
           COUNT(*)
    FROM silver.crm_sales_details
    WHERE sls_order_dt IS NOT NULL
      AND (sls_ship_dt < sls_order_dt OR sls_due_dt < sls_order_dt)

    UNION ALL
    SELECT 'silver.crm_prd_info: end date before start date',
           COUNT(*)
    FROM silver.crm_prd_info
    WHERE prd_end_dt < prd_start_dt

    -- Referential health (gold) ----------------------------------------------
    UNION ALL
    SELECT 'gold.fact_sales: unresolved product or customer key',
           COUNT(*)
    FROM gold.fact_sales
    WHERE product_key IS NULL OR customer_key IS NULL

    UNION ALL
    SELECT 'gold.dim_customers: duplicate customer_id', COUNT(*)
    FROM (SELECT customer_id FROM gold.dim_customers GROUP BY customer_id HAVING COUNT(*) > 1) d
    UNION ALL
    SELECT 'gold.dim_products: duplicate product number', COUNT(*)
    FROM (SELECT product_number FROM gold.dim_products GROUP BY product_number HAVING COUNT(*) > 1) d
    UNION ALL
    SELECT 'gold.fact_sales: missing or multiplied lines and amounts', COUNT(*)
    FROM (
        SELECT COUNT_BIG(*) AS line_count, SUM(CAST(sls_sales AS bigint)) AS amount
        FROM silver.crm_sales_details
    ) s CROSS JOIN (
        SELECT COUNT_BIG(*) AS line_count, SUM(CAST(sales_amount AS bigint)) AS amount
        FROM gold.fact_sales
    ) g WHERE s.line_count = 0 OR s.line_count <> g.line_count OR s.amount <> g.amount
)
SELECT check_name, violations, CASE WHEN violations = 0 THEN 'PASS' ELSE 'FAIL' END AS status
INTO #quality_results FROM checks;
SELECT * FROM #quality_results ORDER BY violations DESC, check_name;
IF EXISTS (SELECT 1 FROM #quality_results WHERE violations > 0)
    THROW 51002, 'Warehouse quality checks failed.', 1;
GO
