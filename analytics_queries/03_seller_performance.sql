-- =============================================================================
-- 03_seller_performance.sql
-- Seller analytics demonstrating:
--   Multi-table JOINs, RANK/DENSE_RANK OVER, HAVING, AVG OVER
-- =============================================================================


-- -----------------------------------------------------------------------
-- C1. Top 20 Sellers by Revenue, Orders, and Average Review
-- -----------------------------------------------------------------------
SELECT
    ds.seller_id,
    ds.seller_city,
    ds.seller_state,
    COUNT(DISTINCT fo.order_sk)                          AS total_orders,
    COUNT(*)                                             AS items_sold,
    ROUND(SUM(oi.price + oi.freight_value), 2)           AS total_revenue,
    ROUND(AVG(oi.price), 2)                              AS avg_item_price,
    ROUND(AVG(fr.review_score), 2)                       AS avg_review_score,
    RANK() OVER (ORDER BY SUM(oi.price + oi.freight_value) DESC) AS revenue_rank
FROM dim_sellers ds
INNER JOIN fct_order_items oi ON ds.seller_sk = oi.seller_sk
INNER JOIN fct_orders fo      ON oi.order_sk = fo.order_sk
LEFT JOIN fct_reviews fr      ON fo.order_sk = fr.order_sk
WHERE fo.order_status = 'delivered'
GROUP BY ds.seller_id, ds.seller_city, ds.seller_state
ORDER BY total_revenue DESC
LIMIT 20;


-- -----------------------------------------------------------------------
-- C2. Low-Performing Sellers (high volume but poor reviews)
-- -----------------------------------------------------------------------
WITH seller_stats AS (
    SELECT
        ds.seller_sk,
        ds.seller_id,
        ds.seller_city,
        COUNT(DISTINCT fo.order_sk)                      AS order_count,
        ROUND(AVG(fr.review_score), 2)                   AS avg_score,
        ROUND(SUM(oi.price), 2)                          AS revenue,
        COUNT(CASE WHEN fo.is_late = TRUE THEN 1 END)    AS late_deliveries
    FROM dim_sellers ds
    INNER JOIN fct_order_items oi ON ds.seller_sk = oi.seller_sk
    INNER JOIN fct_orders fo      ON oi.order_sk = fo.order_sk
    LEFT JOIN fct_reviews fr      ON fo.order_sk = fr.order_sk
    WHERE fo.order_status = 'delivered'
    GROUP BY ds.seller_sk, ds.seller_id, ds.seller_city
    HAVING COUNT(DISTINCT fo.order_sk) >= 10    -- meaningful sample size
)

SELECT
    seller_id,
    seller_city,
    order_count,
    avg_score,
    revenue,
    late_deliveries,
    ROUND(late_deliveries::NUMERIC / NULLIF(order_count, 0) * 100, 2) AS late_pct
FROM seller_stats
WHERE avg_score < 3.0
ORDER BY avg_score ASC, order_count DESC;


-- -----------------------------------------------------------------------
-- C3. Delivery Delay Analysis by Seller (sellers with most late orders)
-- -----------------------------------------------------------------------
SELECT
    ds.seller_id,
    ds.seller_state,
    COUNT(DISTINCT fo.order_sk)                                    AS total_orders,
    COUNT(DISTINCT CASE WHEN fo.is_late THEN fo.order_sk END)      AS late_orders,
    ROUND(
        COUNT(DISTINCT CASE WHEN fo.is_late THEN fo.order_sk END)::NUMERIC
        / NULLIF(COUNT(DISTINCT fo.order_sk), 0) * 100, 2
    )                                                               AS late_pct,
    ROUND(AVG(fo.delivery_days), 1)                                AS avg_delivery_days,
    ROUND(AVG(fo.estimated_days), 1)                               AS avg_estimated_days
FROM dim_sellers ds
INNER JOIN fct_order_items oi ON ds.seller_sk = oi.seller_sk
INNER JOIN fct_orders fo      ON oi.order_sk = fo.order_sk
WHERE fo.order_status = 'delivered'
  AND fo.delivery_days IS NOT NULL
GROUP BY ds.seller_id, ds.seller_state
HAVING COUNT(DISTINCT fo.order_sk) >= 5
ORDER BY late_pct DESC
LIMIT 25;


-- -----------------------------------------------------------------------
-- C4. Seller Ranking per Product Category
--     Window function: DENSE_RANK partitioned by category
-- -----------------------------------------------------------------------
WITH seller_category AS (
    SELECT
        dp.category_name_english                               AS category,
        ds.seller_id,
        SUM(oi.price + oi.freight_value)                       AS category_revenue,
        COUNT(*)                                               AS items_sold
    FROM fct_order_items oi
    INNER JOIN dim_products dp ON oi.product_sk = dp.product_sk
    INNER JOIN dim_sellers ds  ON oi.seller_sk = ds.seller_sk
    INNER JOIN fct_orders fo   ON oi.order_sk = fo.order_sk
    WHERE fo.order_status = 'delivered'
    GROUP BY dp.category_name_english, ds.seller_id
)

SELECT
    category,
    seller_id,
    ROUND(category_revenue, 2)                                   AS revenue,
    items_sold,
    DENSE_RANK() OVER (
        PARTITION BY category
        ORDER BY category_revenue DESC
    )                                                             AS rank_in_category
FROM seller_category
ORDER BY category, rank_in_category
-- Show only the top 3 sellers per category by wrapping in outer query:
;
-- To filter, wrap the above in another CTE and add WHERE rank_in_category <= 3
