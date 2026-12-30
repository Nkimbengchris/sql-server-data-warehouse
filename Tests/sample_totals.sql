-- Exact fixture expectations. Use only with the six checked-in extracts.
IF (SELECT COUNT(*) FROM gold.dim_customers) <> 10
    THROW 51101, 'Expected 10 customers.', 1;
IF (SELECT COUNT(*) FROM gold.dim_products) <> 8
    THROW 51102, 'Expected 8 current products.', 1;
IF (SELECT COUNT(*) FROM gold.fact_sales) <> 11 OR
   (SELECT COALESCE(SUM(sales_amount),0) FROM gold.fact_sales) <> 16601
    THROW 51103, 'Expected 11 sales lines totaling 16601.', 1;
IF NOT EXISTS (SELECT 1 FROM gold.fact_sales WHERE order_number = 'SO43701' AND sales_amount = 36)
    THROW 51104, 'Expected the missing amount to resolve to 36.', 1;
IF (SELECT COALESCE(SUM(sales_amount),0) FROM gold.fact_sales WHERE order_date IS NULL) <> 1200
    THROW 51105, 'Expected an undated amount of 1200.', 1;
GO
