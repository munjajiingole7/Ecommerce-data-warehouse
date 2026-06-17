-- =============================================================================
-- 04_product_analysis.sql
-- Product analytics demonstrating:
--   Multi-table JOINs, ROW_NUMBER, SUM OVER, correlation approximation
-- =============================================================================


-- -----------------------------------------------------------------------
-- D1. Best-Selling Products (by units sold)
-- -----------------------------------------------------------------------
SELECT
    dp.product_id,
    dp.category_name_english                         AS category,
    COUNT(*)                                         AS units_sold,
    ROUND(SUM(oi.price), 2)                          AS total_revenue,
    ROUND(AVG(oi.price), 2)                          AS avg_unit_price,
    ROW_NUMBER() OVER (ORDER BY COUNT(*) DESC)       AS sales_rank
FROM fct_order_items oi
INNER JOIN dim_products dp ON oi.product_sk = dp.product_sk
INNER JOIN fct_orders fo   ON oi.order_sk = fo.order_sk
WHERE fo.order_status = 'delivered'
GROUP BY dp.product_id, dp.category_name_english
ORDER BY units_sold DESC
LIMIT 25;


-- -----------------------------------------------------------------------
-- D2. Category Performance Dashboard
-- -----------------------------------------------------------------------
WITH category_stats AS (
    SELECT
        dp.category_name_english                                 AS category,
        COUNT(*)                                                 AS items_sold,
        COUNT(DISTINCT fo.order_sk)                              AS order_count,
        ROUND(SUM(oi.price + oi.freight_value), 2)               AS total_revenue,
        ROUND(AVG(oi.price), 2)                                  AS avg_price,
        ROUND(AVG(fr.review_score), 2)                           AS avg_review,
        ROUND(AVG(oi.freight_value), 2)                          AS avg_freight,
        ROUND(
            AVG(oi.freight_value) / NULLIF(AVG(oi.price), 0) * 100, 2
        )                                                         AS freight_pct_of_price
    FROM fct_order_items oi
    INNER JOIN dim_products dp ON oi.product_sk = dp.product_sk
    INNER JOIN fct_orders fo   ON oi.order_sk = fo.order_sk
    LEFT JOIN fct_reviews fr   ON fo.order_sk = fr.order_sk
    WHERE fo.order_status = 'delivered'
    GROUP BY dp.category_name_english
    HAVING COUNT(*) >= 10
)

SELECT
    category,
    items_sold,
    order_count,
    total_revenue,
    avg_price,
    avg_review,
    avg_freight,
    freight_pct_of_price,
    RANK() OVER (ORDER BY total_revenue DESC)   AS revenue_rank,
    RANK() OVER (ORDER BY avg_review DESC)      AS review_rank,
    -- Revenue share
    ROUND(
        total_revenue / SUM(total_revenue) OVER () * 100, 2
    )                                            AS revenue_share_pct
FROM category_stats
ORDER BY total_revenue DESC;


-- -----------------------------------------------------------------------
-- D3. Price vs Review Score Correlation (approximate via category buckets)
-- -----------------------------------------------------------------------
WITH price_buckets AS (
    SELECT
        CASE
            WHEN oi.price < 50    THEN '01: Under 50'
            WHEN oi.price < 100   THEN '02: 50-99'
            WHEN oi.price < 200   THEN '03: 100-199'
            WHEN oi.price < 500   THEN '04: 200-499'
            ELSE                       '05: 500+'
        END                                          AS price_range,
        fr.review_score
    FROM fct_order_items oi
    INNER JOIN fct_orders fo  ON oi.order_sk = fo.order_sk
    INNER JOIN fct_reviews fr ON fo.order_sk = fr.order_sk
    WHERE fo.order_status = 'delivered'
)

SELECT
    price_range,
    COUNT(*)                              AS review_count,
    ROUND(AVG(review_score), 2)           AS avg_score,
    COUNT(CASE WHEN review_score >= 4 THEN 1 END) AS positive_reviews,
    COUNT(CASE WHEN review_score <= 2 THEN 1 END) AS negative_reviews,
    ROUND(
        COUNT(CASE WHEN review_score >= 4 THEN 1 END)::NUMERIC
        / NULLIF(COUNT(*), 0) * 100, 2
    )                                      AS positive_rate_pct
FROM price_buckets
GROUP BY price_range
ORDER BY price_range;


-- -----------------------------------------------------------------------
-- D4. Products with High Sales but Low Reviews (improvement candidates)
-- -----------------------------------------------------------------------
WITH product_perf AS (
    SELECT
        dp.product_id,
        dp.category_name_english            AS category,
        COUNT(*)                            AS units_sold,
        ROUND(AVG(fr.review_score), 2)      AS avg_score,
        COUNT(CASE WHEN fr.review_score <= 2 THEN 1 END) AS bad_reviews
    FROM fct_order_items oi
    INNER JOIN dim_products dp ON oi.product_sk = dp.product_sk
    INNER JOIN fct_orders fo   ON oi.order_sk = fo.order_sk
    LEFT JOIN fct_reviews fr   ON fo.order_sk = fr.order_sk
    WHERE fo.order_status = 'delivered'
    GROUP BY dp.product_id, dp.category_name_english
    HAVING COUNT(*) >= 20
       AND AVG(fr.review_score) < 3.0
)

SELECT *
FROM product_perf
ORDER BY units_sold DESC;
