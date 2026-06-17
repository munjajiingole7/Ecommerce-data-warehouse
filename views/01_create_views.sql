-- =============================================================================
-- 01_create_views.sql
-- Reusable analytical views built on the star schema.
-- These can be consumed by BI tools (Metabase, Tableau, Looker, etc.).
-- =============================================================================


-- -----------------------------------------------------------------------
-- vw_revenue_summary
-- Pre-aggregated monthly revenue with growth metrics.
-- -----------------------------------------------------------------------
CREATE OR REPLACE VIEW vw_revenue_summary AS

WITH monthly AS (
    SELECT
        dd.year,
        dd.quarter,
        dd.month,
        TRIM(dd.month_name)                                      AS month_name,
        SUM(oi.price)                                            AS product_revenue,
        SUM(oi.freight_value)                                    AS freight_revenue,
        SUM(oi.price + oi.freight_value)                         AS total_revenue,
        COUNT(DISTINCT fo.order_sk)                              AS order_count,
        COUNT(DISTINCT fo.customer_sk)                           AS unique_customers
    FROM fct_order_items oi
    INNER JOIN fct_orders fo ON oi.order_sk = fo.order_sk
    INNER JOIN dim_dates dd  ON fo.order_date_sk = dd.date_sk
    WHERE fo.order_status = 'delivered'
    GROUP BY dd.year, dd.quarter, dd.month, dd.month_name
)

SELECT
    year,
    quarter,
    month,
    month_name,
    ROUND(product_revenue, 2)                                     AS product_revenue,
    ROUND(freight_revenue, 2)                                     AS freight_revenue,
    ROUND(total_revenue, 2)                                       AS total_revenue,
    order_count,
    unique_customers,
    ROUND(total_revenue / NULLIF(order_count, 0), 2)              AS avg_order_value,
    LAG(total_revenue) OVER (ORDER BY year, month)                AS prev_month_revenue,
    ROUND(
        (total_revenue - LAG(total_revenue) OVER (ORDER BY year, month))
        / NULLIF(LAG(total_revenue) OVER (ORDER BY year, month), 0) * 100,
        2
    )                                                              AS mom_growth_pct
FROM monthly;


-- -----------------------------------------------------------------------
-- vw_customer_summary
-- One row per customer with lifetime metrics.
-- -----------------------------------------------------------------------
CREATE OR REPLACE VIEW vw_customer_summary AS

SELECT
    dc.customer_unique_id,
    dc.customer_city,
    dc.customer_state,
    COUNT(DISTINCT fo.order_sk)                                   AS total_orders,
    ROUND(COALESCE(SUM(oi.price + oi.freight_value), 0), 2)      AS lifetime_value,
    ROUND(AVG(oi.price + oi.freight_value), 2)                    AS avg_item_value,
    MIN(fo.purchase_timestamp)::DATE                              AS first_purchase,
    MAX(fo.purchase_timestamp)::DATE                              AS last_purchase,
    ROUND(AVG(fr.review_score), 2)                                AS avg_review_score,
    COUNT(DISTINCT dp.category_name_english)                      AS categories_bought
FROM dim_customers dc
INNER JOIN fct_orders fo       ON dc.customer_sk = fo.customer_sk
INNER JOIN fct_order_items oi  ON fo.order_sk = oi.order_sk
LEFT JOIN fct_reviews fr       ON fo.order_sk = fr.order_sk
LEFT JOIN dim_products dp      ON oi.product_sk = dp.product_sk
WHERE fo.order_status = 'delivered'
GROUP BY dc.customer_unique_id, dc.customer_city, dc.customer_state;


-- -----------------------------------------------------------------------
-- vw_seller_performance
-- One row per seller with revenue, review, and delivery metrics.
-- -----------------------------------------------------------------------
CREATE OR REPLACE VIEW vw_seller_performance AS

SELECT
    ds.seller_id,
    ds.seller_city,
    ds.seller_state,
    COUNT(DISTINCT fo.order_sk)                                    AS total_orders,
    COUNT(*)                                                      AS items_sold,
    ROUND(SUM(oi.price + oi.freight_value), 2)                    AS total_revenue,
    ROUND(AVG(oi.price), 2)                                       AS avg_item_price,
    ROUND(AVG(fr.review_score), 2)                                AS avg_review_score,
    ROUND(AVG(fo.delivery_days), 1)                               AS avg_delivery_days,
    COUNT(CASE WHEN fo.is_late THEN 1 END)                        AS late_deliveries,
    ROUND(
        COUNT(CASE WHEN fo.is_late THEN 1 END)::NUMERIC
        / NULLIF(COUNT(DISTINCT fo.order_sk), 0) * 100, 2
    )                                                              AS late_delivery_pct,
    COUNT(DISTINCT dp.category_name_english)                      AS categories_sold
FROM dim_sellers ds
INNER JOIN fct_order_items oi ON ds.seller_sk = oi.seller_sk
INNER JOIN fct_orders fo      ON oi.order_sk = fo.order_sk
LEFT JOIN fct_reviews fr      ON fo.order_sk = fr.order_sk
LEFT JOIN dim_products dp     ON oi.product_sk = dp.product_sk
WHERE fo.order_status = 'delivered'
GROUP BY ds.seller_id, ds.seller_city, ds.seller_state;


-- -----------------------------------------------------------------------
-- vw_delivery_metrics
-- State-level delivery performance summary.
-- -----------------------------------------------------------------------
CREATE OR REPLACE VIEW vw_delivery_metrics AS

SELECT
    dc.customer_state                                              AS state,
    COUNT(*)                                                      AS total_orders,
    ROUND(AVG(fo.delivery_days), 1)                               AS avg_delivery_days,
    ROUND(AVG(fo.estimated_days), 1)                              AS avg_estimated_days,
    ROUND(AVG(fo.delivery_days) - AVG(fo.estimated_days), 1)      AS avg_overshoot_days,
    ROUND(
        PERCENTILE_CONT(0.5) WITHIN GROUP (ORDER BY fo.delivery_days), 1
    )                                                              AS median_delivery_days,
    COUNT(CASE WHEN fo.is_late THEN 1 END)                        AS late_orders,
    ROUND(
        COUNT(CASE WHEN fo.is_late THEN 1 END)::NUMERIC
        / NULLIF(COUNT(*), 0) * 100, 2
    )                                                              AS late_pct
FROM fct_orders fo
INNER JOIN dim_customers dc ON fo.customer_sk = dc.customer_sk
WHERE fo.order_status = 'delivered'
  AND fo.delivery_days IS NOT NULL
GROUP BY dc.customer_state;


-- -----------------------------------------------------------------------
-- vw_product_analysis
-- Category-level product performance summary.
-- -----------------------------------------------------------------------
CREATE OR REPLACE VIEW vw_product_analysis AS

SELECT
    dp.category_name_english                                       AS category,
    COUNT(DISTINCT dp.product_id)                                 AS unique_products,
    COUNT(*)                                                      AS units_sold,
    COUNT(DISTINCT fo.order_sk)                                   AS order_count,
    ROUND(SUM(oi.price), 2)                                       AS product_revenue,
    ROUND(SUM(oi.freight_value), 2)                               AS freight_revenue,
    ROUND(AVG(oi.price), 2)                                       AS avg_unit_price,
    ROUND(AVG(fr.review_score), 2)                                AS avg_review_score,
    ROUND(AVG(dp.product_weight_g), 0)                            AS avg_weight_g,
    ROUND(
        SUM(oi.price) / NULLIF(SUM(SUM(oi.price)) OVER (), 0) * 100, 2
    )                                                              AS revenue_share_pct
FROM fct_order_items oi
INNER JOIN dim_products dp ON oi.product_sk = dp.product_sk
INNER JOIN fct_orders fo   ON oi.order_sk = fo.order_sk
LEFT JOIN fct_reviews fr   ON fo.order_sk = fr.order_sk
WHERE fo.order_status = 'delivered'
GROUP BY dp.category_name_english;
