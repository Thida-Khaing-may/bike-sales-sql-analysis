/*
===============================================================================
Bike Sales: My Business Analysis
===============================================================================
After exploring the data, I wanted to answer five business questions:
    1. Which products make the most profit?
    2. Which customers come back?
    3. How much does the company depend on bikes?
    4. Which products never sold?
    5. Can I trust this data?
Section 6 creates the views for my dashboard.

Before running: load the gold tables with 00_init_database.sql.

How I calculate things:
    - Profit = sales - (product cost x quantity). This is only an estimate,
      because the data has no shipping, salary, marketing or tax costs.
    - Repeat customer = a customer with 2 or more orders.

Based on the SQL Data Analytics Project by Data With Baraa.
===============================================================================
*/

USE DataWarehouseAnalytics;
GO

/*
===============================================================================
1. PROFIT
The course looks mostly at sales. I also want to know what is left after
paying for the products.
===============================================================================
*/

-- 1.1 How much profit does the company make in total?
-- NULLIF turns 0 into NULL, so the margin never divides by zero.
-- Result: about 11.7M profit on 29.4M sales, a 39.8% margin.
SELECT
    SUM(f.sales_amount) AS total_sales,
    SUM(p.cost * f.quantity) AS total_cost,
    SUM(f.sales_amount - p.cost * f.quantity) AS gross_profit,
    CAST(100.0 * SUM(f.sales_amount - p.cost * f.quantity)
         / NULLIF(SUM(f.sales_amount), 0) AS DECIMAL(5, 1)) AS margin_pct
FROM gold.fact_sales f
INNER JOIN gold.dim_products p
    ON p.product_key = f.product_key;

-- 1.2 Which category makes the most profit?
-- I show the margin too, because high profit does not always mean high margin.
-- Result: bikes make the most profit, but accessories have the best margin (62.8%).
SELECT
    p.category,
    SUM(f.sales_amount) AS total_sales,
    SUM(f.sales_amount - p.cost * f.quantity) AS gross_profit,
    CAST(100.0 * SUM(f.sales_amount - p.cost * f.quantity)
         / NULLIF(SUM(f.sales_amount), 0) AS DECIMAL(5, 1)) AS margin_pct
FROM gold.fact_sales f
INNER JOIN gold.dim_products p
    ON p.product_key = f.product_key
GROUP BY p.category
ORDER BY gross_profit DESC;

-- 1.3 Which 10 products make the most profit?
-- I group by product_key as well as the name, so each product stays separate.
-- Result: the top 6 are all Mountain-200 bikes.
SELECT TOP 10
    p.product_name,
    p.subcategory,
    SUM(f.quantity) AS units_sold,
    SUM(f.sales_amount) AS total_sales,
    SUM(f.sales_amount - p.cost * f.quantity) AS gross_profit,
    CAST(100.0 * SUM(f.sales_amount - p.cost * f.quantity)
         / NULLIF(SUM(f.sales_amount), 0) AS DECIMAL(5, 1)) AS margin_pct
FROM gold.fact_sales f
INNER JOIN gold.dim_products p
    ON p.product_key = f.product_key
GROUP BY p.product_key, p.product_name, p.subcategory
ORDER BY gross_profit DESC;

-- 1.4 Which products have the lowest margin?
-- Only products with sales are here, because of the INNER JOIN.
-- Result: mostly jerseys and caps, at 22% to 24%.
SELECT TOP 10
    p.product_name,
    p.subcategory,
    SUM(f.sales_amount) AS total_sales,
    SUM(f.sales_amount - p.cost * f.quantity) AS gross_profit,
    CAST(100.0 * SUM(f.sales_amount - p.cost * f.quantity)
         / NULLIF(SUM(f.sales_amount), 0) AS DECIMAL(5, 1)) AS margin_pct
FROM gold.fact_sales f
INNER JOIN gold.dim_products p
    ON p.product_key = f.product_key
GROUP BY p.product_key, p.product_name, p.subcategory
ORDER BY margin_pct, total_sales DESC;
GO

/*
===============================================================================
2. REPEAT CUSTOMERS
I want to see how many customers order again and how much they are worth.
===============================================================================
*/

-- 2.1 How many customers come back, and how much do they spend?
-- Step 1: count the orders of each customer. One order can have many rows, so I use DISTINCT.
-- Step 2: label each customer as Repeat or One-time.
-- Step 3: compare the two groups.
-- Result: 37.1% of customers are repeat customers, and they bring in 77% of sales.
WITH customer_orders AS (
    SELECT
        customer_key,
        COUNT(DISTINCT order_number) AS total_orders,
        SUM(sales_amount) AS total_sales
    FROM gold.fact_sales
    GROUP BY customer_key
),
labelled AS (
    SELECT
        CASE WHEN total_orders >= 2 THEN 'Repeat' ELSE 'One-time' END AS customer_type,
        total_sales
    FROM customer_orders
)
SELECT
    customer_type,
    COUNT(*) AS customers,
    CAST(100.0 * COUNT(*) / SUM(COUNT(*)) OVER () AS DECIMAL(5, 1)) AS customers_pct,
    SUM(total_sales) AS total_sales,
    CAST(100.0 * SUM(total_sales) / SUM(SUM(total_sales)) OVER () AS DECIMAL(5, 1)) AS sales_pct,
    SUM(total_sales) / COUNT(*) AS avg_sales_per_customer
FROM labelled
GROUP BY customer_type
ORDER BY total_sales DESC;

-- 2.2 Which countries have the most loyal customers?
-- Result: Australia is highest (71.9%). The United States has the most customers,
-- but only 23.2% of them came back.
WITH customer_orders AS (
    SELECT customer_key, COUNT(DISTINCT order_number) AS total_orders
    FROM gold.fact_sales
    GROUP BY customer_key
)
SELECT
    c.country,
    COUNT(*) AS customers,
    SUM(CASE WHEN o.total_orders >= 2 THEN 1 ELSE 0 END) AS repeat_customers,
    CAST(100.0 * SUM(CASE WHEN o.total_orders >= 2 THEN 1 ELSE 0 END)
         / COUNT(*) AS DECIMAL(5, 1)) AS repeat_rate_pct
FROM customer_orders o
INNER JOIN gold.dim_customers c
    ON c.customer_key = o.customer_key
GROUP BY c.country
ORDER BY repeat_rate_pct DESC;

-- 2.3 Does the repeat rate depend on when the customer joined?
-- Result: around 90% for 2011 and 2012, but only 15.5% for 2013.
-- Be careful: customers from 2013 had less time to order again, so this does
-- not prove that loyalty went down.
WITH customer_orders AS (
    SELECT
        customer_key,
        MIN(order_date) AS first_order,
        COUNT(DISTINCT order_number) AS total_orders
    FROM gold.fact_sales
    WHERE order_date IS NOT NULL
    GROUP BY customer_key
)
SELECT
    YEAR(first_order) AS first_order_year,
    COUNT(*) AS customers,
    SUM(CASE WHEN total_orders >= 2 THEN 1 ELSE 0 END) AS repeat_customers,
    CAST(100.0 * SUM(CASE WHEN total_orders >= 2 THEN 1 ELSE 0 END)
         / COUNT(*) AS DECIMAL(5, 1)) AS repeat_rate_pct
FROM customer_orders
GROUP BY YEAR(first_order)
ORDER BY first_order_year;

-- 2.4 Does the first purchase matter?
-- DENSE_RANK numbers the orders of each customer, so order_no = 1 is the first order.
-- I use only customers who joined in 2013, to make the comparison fairer.
-- Result: 21% came back when the first order had no bike, and 2.2% when it had one.
-- This makes sense, because people do not buy a new bike very often.
WITH numbered AS (
    SELECT
        f.customer_key,
        f.order_number,
        f.order_date,
        p.category,
        DENSE_RANK() OVER (PARTITION BY f.customer_key
                           ORDER BY f.order_date, f.order_number) AS order_no
    FROM gold.fact_sales f
    INNER JOIN gold.dim_products p
        ON p.product_key = f.product_key
    WHERE f.order_date IS NOT NULL
),
per_customer AS (
    SELECT
        customer_key,
        MIN(order_date) AS first_order,
        MAX(order_no) AS total_orders,
        MAX(CASE WHEN order_no = 1 AND category = 'Bikes' THEN 1 ELSE 0 END) AS first_had_bike
    FROM numbered
    GROUP BY customer_key
)
SELECT
    CASE WHEN first_had_bike = 1 THEN 'First order had a bike'
         ELSE 'First order had no bike' END AS first_order_type,
    COUNT(*) AS customers,
    CAST(100.0 * SUM(CASE WHEN total_orders >= 2 THEN 1 ELSE 0 END)
         / COUNT(*) AS DECIMAL(5, 1)) AS repeat_rate_pct
FROM per_customer
WHERE YEAR(first_order) = 2013
GROUP BY first_had_bike
ORDER BY repeat_rate_pct DESC;
GO

/*
===============================================================================
3. RISK
If most of the money comes from one category, a bad year there hurts the
whole company. Here I measure how big that risk is.
===============================================================================
*/

-- 3.1 How much of the sales and profit comes from each category?
-- SUM() OVER () gives the total of all categories, so I can calculate each share.
-- Result: bikes are 96.5% of sales and 95.1% of profit.
WITH category_totals AS (
    SELECT
        p.category,
        SUM(f.sales_amount) AS total_sales,
        SUM(f.sales_amount - p.cost * f.quantity) AS gross_profit
    FROM gold.fact_sales f
    INNER JOIN gold.dim_products p
        ON p.product_key = f.product_key
    GROUP BY p.category
)
SELECT
    category,
    total_sales,
    CAST(100.0 * total_sales / SUM(total_sales) OVER () AS DECIMAL(5, 1)) AS sales_pct,
    gross_profit,
    CAST(100.0 * gross_profit / SUM(gross_profit) OVER () AS DECIMAL(5, 1)) AS profit_pct
FROM category_totals
ORDER BY total_sales DESC;

-- 3.2 What happens if bike sales fall by 10%, 20% or 30%?
-- I use 2013 because it is the last full year in the data.
-- I assume that other sales and the bike margin do not change.
-- Result: a 20% fall in bike sales cuts total profit by about 18%.
WITH base AS (
    SELECT
        SUM(f.sales_amount) AS total_sales,
        SUM(f.sales_amount - p.cost * f.quantity) AS total_profit,
        SUM(CASE WHEN p.category = 'Bikes' THEN f.sales_amount ELSE 0 END) AS bike_sales,
        SUM(CASE WHEN p.category = 'Bikes'
                 THEN f.sales_amount - p.cost * f.quantity ELSE 0 END) AS bike_profit,
        SUM(CASE WHEN p.category <> 'Bikes' THEN f.sales_amount ELSE 0 END) AS other_sales
    FROM gold.fact_sales f
    INNER JOIN gold.dim_products p
        ON p.product_key = f.product_key
    WHERE f.order_date >= '2013-01-01'
      AND f.order_date < '2014-01-01'
),
scenarios AS (
    SELECT 10 AS drop_pct
    UNION ALL SELECT 20
    UNION ALL SELECT 30
)
SELECT
    s.drop_pct AS bike_drop_pct,
    CAST(b.bike_sales * s.drop_pct / 100.0 AS DECIMAL(12, 0)) AS sales_lost,
    CAST(b.bike_profit * s.drop_pct / 100.0 AS DECIMAL(12, 0)) AS profit_lost,
    CAST(1.0 * b.bike_profit * s.drop_pct / b.total_profit AS DECIMAL(5, 1)) AS total_profit_drop_pct,
    -- How many times bigger other sales must be to replace the lost bike sales
    CAST(1 + (b.bike_sales * s.drop_pct / 100.0) / b.other_sales AS DECIMAL(5, 1)) AS other_sales_must_grow_x
FROM base b
CROSS JOIN scenarios s
ORDER BY s.drop_pct;

-- 3.3 Do people buy other things together with a bike?
-- For each 2013 order, I check if it has a bike and if it has something else.
-- Result: 87.6% of bike orders also had an accessory or clothing. So if bike sales
-- fall, accessory and clothing sales could fall too.
WITH order_content AS (
    SELECT
        f.order_number,
        MAX(CASE WHEN p.category = 'Bikes' THEN 1 ELSE 0 END) AS has_bike,
        MAX(CASE WHEN p.category <> 'Bikes' THEN 1 ELSE 0 END) AS has_other
    FROM gold.fact_sales f
    INNER JOIN gold.dim_products p
        ON p.product_key = f.product_key
    WHERE f.order_date >= '2013-01-01'
      AND f.order_date < '2014-01-01'
    GROUP BY f.order_number
)
SELECT
    COUNT(*) AS bike_orders,
    SUM(has_other) AS bike_orders_with_extras,
    CAST(100.0 * SUM(has_other) / COUNT(*) AS DECIMAL(5, 1)) AS with_extras_pct
FROM order_content
WHERE has_bike = 1;
GO

/*
===============================================================================
4. UNSOLD PRODUCTS
165 of the 295 products have no sales. I check where they are before
suggesting that any of them should be dropped.
===============================================================================
*/

-- 4.1 Which categories have the unsold products?
-- The LEFT JOIN keeps every product. If there is no match in sales, it never sold.
-- Result: 127 of the 165 are components, and no component was ever sold.
-- They may be sold somewhere else or used as parts, so I would ask before dropping them.
SELECT
    COALESCE(p.category, 'No category') AS category,
    COUNT(*) AS products,
    SUM(CASE WHEN s.product_key IS NULL THEN 1 ELSE 0 END) AS never_sold
FROM gold.dim_products p
LEFT JOIN (SELECT DISTINCT product_key FROM gold.fact_sales) s
    ON s.product_key = p.product_key
GROUP BY COALESCE(p.category, 'No category')
ORDER BY never_sold DESC;

-- 4.2 Which unsold products should be checked first?
-- These 31 products are in categories that do sell, so having no sales is unusual.
SELECT
    p.category,
    p.subcategory,
    p.product_name,
    p.cost,
    p.start_date
FROM gold.dim_products p
WHERE p.category IN ('Bikes', 'Accessories', 'Clothing')
  AND NOT EXISTS (
        SELECT 1
        FROM gold.fact_sales f
        WHERE f.product_key = p.product_key
      )
ORDER BY p.category, p.subcategory, p.product_name;
GO

/*
===============================================================================
5. DATA QUALITY
I check for missing and wrong values, so I know how far I can trust my results.
===============================================================================
*/

-- 5.1 All my checks in one table. 0 means I found no problem.
-- Result: some values are missing, but sales always match quantity x price
-- and every sale has a valid product and customer.
SELECT 'Sales rows with no order date' AS check_name, COUNT(*) AS problem_rows
FROM gold.fact_sales WHERE order_date IS NULL
UNION ALL
SELECT 'Products with no category', COUNT(*)
FROM gold.dim_products WHERE category IS NULL
UNION ALL
SELECT 'Products with cost of 0 or missing', COUNT(*)
FROM gold.dim_products WHERE cost IS NULL OR cost = 0
UNION ALL
SELECT 'Customers with country n/a', COUNT(*)
FROM gold.dim_customers WHERE country IS NULL OR country = 'n/a'
UNION ALL
SELECT 'Customers with no birthdate', COUNT(*)
FROM gold.dim_customers WHERE birthdate IS NULL
UNION ALL
SELECT 'Sales not equal to quantity * price', COUNT(*)
FROM gold.fact_sales WHERE sales_amount <> quantity * price
UNION ALL
SELECT 'Shipped before ordered', COUNT(*)
FROM gold.fact_sales WHERE shipping_date < order_date
UNION ALL
SELECT 'Sales with an unknown product', COUNT(*)
FROM gold.fact_sales f
WHERE NOT EXISTS (SELECT 1 FROM gold.dim_products p WHERE p.product_key = f.product_key)
UNION ALL
SELECT 'Sales with an unknown customer', COUNT(*)
FROM gold.fact_sales f
WHERE NOT EXISTS (SELECT 1 FROM gold.dim_customers c WHERE c.customer_key = f.customer_key);

-- 5.2 Which sales have no order date?
-- Result: 19 rows, worth only 4,992. They count in the totals, but not in
-- queries that filter by date.
SELECT *
FROM gold.fact_sales
WHERE order_date IS NULL;

-- 5.3 Which products have no category?
-- Result: 7 products, and all of them are pedals.
SELECT product_key, product_number, product_name, category_id, cost
FROM gold.dim_products
WHERE category IS NULL;
GO

/*
===============================================================================
6. DASHBOARD VIEWS
These views do the joins and calculations once, so Power BI or Tableau can
use them directly.
===============================================================================
*/

-- 6.1 Sales view: one row for each sales line, with product, country and profit.
-- The LEFT JOINs make sure that no sale is lost.
CREATE OR ALTER VIEW gold.vw_dashboard_sales AS
SELECT
    f.order_number,
    f.order_date,
    f.product_key,
    f.customer_key,
    p.product_name,
    p.category,
    p.subcategory,
    c.country,
    f.quantity,
    f.sales_amount,
    p.cost * f.quantity AS total_cost,
    f.sales_amount - p.cost * f.quantity AS gross_profit
FROM gold.fact_sales f
LEFT JOIN gold.dim_products p
    ON p.product_key = f.product_key
LEFT JOIN gold.dim_customers c
    ON c.customer_key = f.customer_key;
GO

-- 6.2 Customer view: one row for each customer, with orders, sales and customer type.
CREATE OR ALTER VIEW gold.vw_dashboard_customers AS
SELECT
    c.customer_key,
    c.country,
    c.gender,
    MIN(f.order_date) AS first_order_date,
    COUNT(DISTINCT f.order_number) AS total_orders,
    SUM(f.sales_amount) AS total_sales,
    CASE WHEN COUNT(DISTINCT f.order_number) >= 2
         THEN 'Repeat' ELSE 'One-time' END AS customer_type
FROM gold.dim_customers c
INNER JOIN gold.fact_sales f
    ON f.customer_key = c.customer_key
GROUP BY c.customer_key, c.country, c.gender;
GO

-- 6.3 Product view: one row for each product.
-- I start from the products table so that unsold products are included too.
-- COALESCE shows 0 instead of NULL for them.
CREATE OR ALTER VIEW gold.vw_dashboard_products AS
SELECT
    p.product_key,
    p.product_name,
    COALESCE(p.category, 'No category') AS category,
    p.subcategory,
    COALESCE(SUM(f.quantity), 0) AS units_sold,
    COALESCE(SUM(f.sales_amount), 0) AS total_sales,
    COALESCE(SUM(f.sales_amount - p.cost * f.quantity), 0) AS gross_profit,
    CASE WHEN COUNT(f.order_number) = 0
         THEN 'Never sold' ELSE 'Sold' END AS sales_status
FROM gold.dim_products p
LEFT JOIN gold.fact_sales f
    ON f.product_key = p.product_key
GROUP BY p.product_key, p.product_name, p.category, p.subcategory;
GO

-- 6.4 Final check: both rows should show the same totals as query 1.1.
SELECT 'sales view' AS source, SUM(sales_amount) AS total_sales, SUM(gross_profit) AS gross_profit
FROM gold.vw_dashboard_sales
UNION ALL
SELECT 'products view', SUM(total_sales), SUM(gross_profit)
FROM gold.vw_dashboard_products;
