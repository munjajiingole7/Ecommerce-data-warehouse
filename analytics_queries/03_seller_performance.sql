-- =============================================================================
-- Simple Seller Performance SQL (Interview Ready)
-- =============================================================================


-- -----------------------------------------------------------------------
-- 1. Top Sellers by Revenue & Orders
-- -----------------------------------------------------------------------
SELECT
    ds.seller_id,
    ds.seller_city,
    COUNT(DISTINCT fo.order_sk) AS total_orders,
    SUM(oi.price + oi.freight_value) AS total_revenue,
    AVG(fr.review_score) AS avg_review_score
FROM dim_sellers ds
INNER JOIN fct_order_items oi 
    ON ds.seller_sk = oi.seller_sk
INNER JOIN fct_orders fo 
    ON oi.order_sk = fo.order_sk
LEFT JOIN fct_reviews fr 
    ON fo.order_sk = fr.order_sk
WHERE fo.order_status = 'delivered'
GROUP BY ds.seller_id, ds.seller_city
ORDER BY total_revenue DESC
LIMIT 20;


-- -----------------------------------------------------------------------
-- 2. Low Performing Sellers (Low Rating + Enough Orders)
-- -----------------------------------------------------------------------
SELECT
    ds.seller_id,
    ds.seller_city,
    COUNT(DISTINCT fo.order_sk) AS total_orders,
    SUM(oi.price) AS revenue,
    AVG(fr.review_score) AS avg_review_score,
    SUM(CASE WHEN fo.is_late = TRUE THEN 1 ELSE 0 END) AS late_orders
FROM dim_sellers ds
INNER JOIN fct_order_items oi 
    ON ds.seller_sk = oi.seller_sk
INNER JOIN fct_orders fo 
    ON oi.order_sk = fo.order_sk
LEFT JOIN fct_reviews fr 
    ON fo.order_sk = fr.order_sk
WHERE fo.order_status = 'delivered'
GROUP BY ds.seller_id, ds.seller_city
HAVING COUNT(DISTINCT fo.order_sk) >= 10
   AND AVG(fr.review_score) < 3
ORDER BY avg_review_score ASC;


-- -----------------------------------------------------------------------
-- 3. Delivery Delay Analysis (Seller Reliability)
-- -----------------------------------------------------------------------
SELECT
    ds.seller_id,
    COUNT(DISTINCT fo.order_sk) AS total_orders,
    SUM(CASE WHEN fo.is_late = TRUE THEN 1 ELSE 0 END) AS late_orders,
    ROUND(
        SUM(CASE WHEN fo.is_late = TRUE THEN 1 ELSE 0 END) * 100.0
        / COUNT(DISTINCT fo.order_sk), 2
    ) AS late_percentage,
    AVG(fo.delivery_days) AS avg_delivery_days
FROM dim_sellers ds
INNER JOIN fct_order_items oi 
    ON ds.seller_sk = oi.seller_sk
INNER JOIN fct_orders fo 
    ON oi.order_sk = fo.order_sk
WHERE fo.order_status = 'delivered'
GROUP BY ds.seller_id
HAVING COUNT(DISTINCT fo.order_sk) >= 5
ORDER BY late_percentage DESC
LIMIT 20;


-- -----------------------------------------------------------------------
-- 4. Seller Performance by Category (Simple Ranking View)
-- -----------------------------------------------------------------------
SELECT
    dp.category_name_english AS category,
    ds.seller_id,
    SUM(oi.price + oi.freight_value) AS revenue,
    COUNT(*) AS items_sold
FROM fct_order_items oi
INNER JOIN dim_products dp 
    ON oi.product_sk = dp.product_sk
INNER JOIN dim_sellers ds 
    ON oi.seller_sk = ds.seller_sk
INNER JOIN fct_orders fo 
    ON oi.order_sk = fo.order_sk
WHERE fo.order_status = 'delivered'
GROUP BY dp.category_name_english, ds.seller_id
ORDER BY category, revenue DESC;
