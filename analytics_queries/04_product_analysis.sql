-- =============================================================================
-- Simple Product Analytics SQL (Interview Ready)
-- =============================================================================


-- -----------------------------------------------------------------------
-- 1. Best-Selling Products
-- -----------------------------------------------------------------------
SELECT
    dp.product_id,
    dp.category_name_english AS category,
    COUNT(*) AS units_sold,
    SUM(oi.price) AS total_revenue,
    AVG(oi.price) AS avg_price
FROM fct_order_items oi
INNER JOIN dim_products dp 
    ON oi.product_sk = dp.product_sk
INNER JOIN fct_orders fo 
    ON oi.order_sk = fo.order_sk
WHERE fo.order_status = 'delivered'
GROUP BY dp.product_id, dp.category_name_english
ORDER BY units_sold DESC
LIMIT 20;


-- -----------------------------------------------------------------------
-- 2. Category Performance Overview
-- -----------------------------------------------------------------------
SELECT
    dp.category_name_english AS category,
    COUNT(*) AS items_sold,
    SUM(oi.price + oi.freight_value) AS total_revenue,
    AVG(oi.price) AS avg_price,
    AVG(fr.review_score) AS avg_review_score
FROM fct_order_items oi
INNER JOIN dim_products dp 
    ON oi.product_sk = dp.product_sk
INNER JOIN fct_orders fo 
    ON oi.order_sk = fo.order_sk
LEFT JOIN fct_reviews fr 
    ON fo.order_sk = fr.order_sk
WHERE fo.order_status = 'delivered'
GROUP BY dp.category_name_english
ORDER BY total_revenue DESC;


-- -----------------------------------------------------------------------
-- 3. Price vs Customer Rating (Simple Bucket Analysis)
-- -----------------------------------------------------------------------
SELECT
    CASE
        WHEN oi.price < 50 THEN 'Under 50'
        WHEN oi.price BETWEEN 50 AND 100 THEN '50-100'
        WHEN oi.price BETWEEN 101 AND 200 THEN '100-200'
        WHEN oi.price BETWEEN 201 AND 500 THEN '200-500'
        ELSE '500+'
    END AS price_range,

    COUNT(*) AS total_reviews,
    AVG(fr.review_score) AS avg_rating
FROM fct_order_items oi
INNER JOIN fct_orders fo 
    ON oi.order_sk = fo.order_sk
INNER JOIN fct_reviews fr 
    ON fo.order_sk = fr.order_sk
WHERE fo.order_status = 'delivered'
GROUP BY 
    CASE
        WHEN oi.price < 50 THEN 'Under 50'
        WHEN oi.price BETWEEN 50 AND 100 THEN '50-100'
        WHEN oi.price BETWEEN 101 AND 200 THEN '100-200'
        WHEN oi.price BETWEEN 201 AND 500 THEN '200-500'
        ELSE '500+'
    END
ORDER BY price_range;


-- -----------------------------------------------------------------------
-- 4. Underperforming Products (High Sales, Low Rating)
-- -----------------------------------------------------------------------
SELECT
    dp.product_id,
    dp.category_name_english AS category,
    COUNT(*) AS units_sold,
    AVG(fr.review_score) AS avg_rating
FROM fct_order_items oi
INNER JOIN dim_products dp 
    ON oi.product_sk = dp.product_sk
INNER JOIN fct_orders fo 
    ON oi.order_sk = fo.order_sk
LEFT JOIN fct_reviews fr 
    ON fo.order_sk = fr.order_sk
WHERE fo.order_status = 'delivered'
GROUP BY dp.product_id, dp.category_name_english
HAVING COUNT(*) >= 20
   AND AVG(fr.review_score) < 3
ORDER BY units_sold DESC;
