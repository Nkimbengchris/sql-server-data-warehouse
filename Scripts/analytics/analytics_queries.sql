/*
===============================================================================
Analytics Queries: Gold Layer
===============================================================================
Script Purpose:
    The reporting questions the warehouse was built to answer, written against
    gold only. Because metric definitions live in the gold views, every query
    below agrees with every other query by construction.

      1. Monthly sales trend (revenue, orders, customers)
      2. Revenue by product category and subcategory
      3. Top 10 products by revenue
      4. Revenue and customers by country
      5. Customer value segments (VIP / Regular / New)
===============================================================================
*/

-- 1. Monthly sales trend ------------------------------------------------------
SELECT
    DATETRUNC(month, order_date)        AS order_month,
    SUM(sales_amount)                   AS total_sales,
    COUNT(DISTINCT order_number)        AS total_orders,
    COUNT(DISTINCT customer_key)        AS active_customers,
    SUM(quantity)                       AS units_sold
FROM gold.fact_sales
WHERE order_date IS NOT NULL
GROUP BY DATETRUNC(month, order_date)
ORDER BY order_month;
GO

-- 2. Revenue by category / subcategory ---------------------------------------
SELECT
    p.category,
    p.subcategory,
    SUM(f.sales_amount)                 AS total_sales,
    SUM(f.quantity)                     AS units_sold,
    COUNT(DISTINCT f.order_number)      AS total_orders
FROM gold.fact_sales f
JOIN gold.dim_products p
    ON f.product_key = p.product_key
GROUP BY p.category, p.subcategory
ORDER BY total_sales DESC;
GO

-- 3. Top 10 products by revenue ----------------------------------------------
SELECT TOP (10)
    p.product_name,
    p.category,
    p.product_line,
    SUM(f.sales_amount)                 AS total_sales,
    SUM(f.quantity)                     AS units_sold,
    AVG(CAST(f.price AS FLOAT))         AS avg_price
FROM gold.fact_sales f
JOIN gold.dim_products p
    ON f.product_key = p.product_key
GROUP BY p.product_name, p.category, p.product_line
ORDER BY total_sales DESC;
GO

-- 4. Revenue and customers by country ----------------------------------------
SELECT
    c.country,
    COUNT(DISTINCT c.customer_key)      AS customers,
    SUM(f.sales_amount)                 AS total_sales,
    SUM(f.sales_amount) * 1.0
        / NULLIF(COUNT(DISTINCT c.customer_key), 0) AS sales_per_customer
FROM gold.fact_sales f
JOIN gold.dim_customers c
    ON f.customer_key = c.customer_key
GROUP BY c.country
ORDER BY total_sales DESC;
GO

-- 5. Customer value segments ---------------------------------------------------
-- VIP:     at least 12 months of history and over 5,000 lifetime spend
-- Regular: at least 12 months of history, 5,000 or under
-- New:     under 12 months of history
WITH customer_spend AS (
    SELECT
        c.customer_key,
        c.customer_number,
        SUM(f.sales_amount)             AS lifetime_spend,
        DATEDIFF(month, MIN(f.order_date), MAX(f.order_date)) AS history_months
    FROM gold.fact_sales f
    JOIN gold.dim_customers c
        ON f.customer_key = c.customer_key
    WHERE f.order_date IS NOT NULL
    GROUP BY c.customer_key, c.customer_number
)
SELECT
    CASE
        WHEN history_months >= 12 AND lifetime_spend > 5000 THEN 'VIP'
        WHEN history_months >= 12                           THEN 'Regular'
        ELSE 'New'
    END                                 AS segment,
    COUNT(*)                            AS customers,
    SUM(lifetime_spend)                 AS segment_revenue
FROM customer_spend
GROUP BY
    CASE
        WHEN history_months >= 12 AND lifetime_spend > 5000 THEN 'VIP'
        WHEN history_months >= 12                           THEN 'Regular'
        ELSE 'New'
    END
ORDER BY segment_revenue DESC;
GO

-- Reconcile monthly reporting to the full population.
SELECT SUM(sales_amount) AS all_sales,
       SUM(CASE WHEN order_date IS NULL THEN sales_amount ELSE 0 END) AS undated,
       SUM(CASE WHEN order_date IS NOT NULL THEN sales_amount ELSE 0 END) AS dated
FROM gold.fact_sales;
GO
