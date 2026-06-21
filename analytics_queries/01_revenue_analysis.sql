-- =============================================================================
-- Simple Revenue Analysis SQL (Beginner / Interview Ready)
-- =============================================================================

-- -----------------------------------------------------------------------
-- 1. Total Revenue (Overall Sales)
-- -----------------------------------------------------------------------
SELECT
    SUM(oi.price) + SUM(oi.freight_value) AS total_revenue,
    COUNT(DISTINCT fo.order_id)           AS total_orders
FROM fct_order_items oi
INNER JOIN fct_orders fo 
    ON oi.order_sk = fo.order_sk
WHERE fo.order_status = 'delivered';


-- -----------------------------------------------------------------------
-- 2. Monthly Revenue Trend
-- -----------------------------------------------------------------------
SELECT
    dd.year,
    dd.month,
    SUM(oi.price + oi.freight_value) AS monthly_revenue,
    COUNT(DISTINCT fo.order_id)      AS total_orders
FROM fct_order_items oi
INNER JOIN fct_orders fo 
    ON oi.order_sk = fo.order_sk
INNER JOIN dim_dates dd 
    ON fo.order_date_sk = dd.date_sk
WHERE fo.order_status = 'delivered'
GROUP BY dd.year, dd.month
ORDER BY dd.year, dd.month;


-- -----------------------------------------------------------------------
-- 3. Revenue by Product Category
-- -----------------------------------------------------------------------
SELECT
    dp.category_name_english AS category,
    SUM(oi.price + oi.freight_value) AS revenue
FROM fct_order_items oi
INNER JOIN dim_products dp 
    ON oi.product_sk = dp.product_sk
INNER JOIN fct_orders fo 
    ON oi.order_sk = fo.order_sk
WHERE fo.order_status = 'delivered'
GROUP BY dp.category_name_english
ORDER BY revenue DESC;


-- -----------------------------------------------------------------------
-- 4. Top Sellers by Revenue
-- -----------------------------------------------------------------------
SELECT
    ds.seller_id,
    ds.seller_city,
    SUM(oi.price + oi.freight_value) AS total_revenue,
    COUNT(*) AS items_sold
FROM fct_order_items oi
INNER JOIN dim_sellers ds 
    ON oi.seller_sk = ds.seller_sk
INNER JOIN fct_orders fo 
    ON oi.order_sk = fo.order_sk
WHERE fo.order_status = 'delivered'
GROUP BY ds.seller_id, ds.seller_city
ORDER BY total_revenue DESC
LIMIT 10;


-- -----------------------------------------------------------------------
-- 5. Quarterly Revenue
-- -----------------------------------------------------------------------
SELECT
    dd.year,
    dd.quarter,
    SUM(oi.price + oi.freight_value) AS revenue
FROM fct_order_items oi
INNER JOIN fct_orders fo 
    ON oi.order_sk = fo.order_sk
INNER JOIN dim_dates dd 
    ON fo.order_date_sk = dd.date_sk
WHERE fo.order_status = 'delivered'
GROUP BY dd.year, dd.quarter
ORDER BY dd.year, dd.quarter;
