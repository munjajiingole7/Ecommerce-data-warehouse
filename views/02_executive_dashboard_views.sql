-- =============================================================================
-- 02_executive_dashboard_views.sql
-- High-level views designed for C-suite / executive dashboards.
-- Each view produces a single result set that maps directly to a dashboard card,
-- KPI tile, or chart widget in tools like Metabase, Tableau, or Looker.
-- =============================================================================


-- -----------------------------------------------------------------------
-- vw_exec_kpi_snapshot
-- Purpose: Single-row summary of all key business metrics.
-- Dashboard use: KPI tiles at the top of the executive dashboard.
-- -----------------------------------------------------------------------
CREATE OR REPLACE VIEW vw_exec_kpi_snapshot AS

WITH revenue AS (
    SELECT
        SUM(oi.price + oi.freight_value)          AS total_revenue,
        SUM(oi.price)                             AS product_revenue,
        COUNT(DISTINCT fo.order_sk)               AS total_orders,
        COUNT(DISTINCT fo.customer_sk)            AS unique_customers
    FROM fct_order_items oi
    INNER JOIN fct_orders fo ON oi.order_sk = fo.order_sk
    WHERE fo.order_status = 'delivered'
),

delivery AS (
    SELECT
        ROUND(AVG(delivery_days), 1)                               AS avg_delivery_days,
        ROUND(
            COUNT(CASE WHEN is_late THEN 1 END)::NUMERIC
            / NULLIF(COUNT(*), 0) * 100, 2
        )                                                           AS late_delivery_pct
    FROM fct_orders
    WHERE order_status = 'delivered'
      AND delivery_days IS NOT NULL
),

reviews AS (
    SELECT
        ROUND(AVG(review_score), 2) AS avg_review_score,
        COUNT(*)                    AS total_reviews
    FROM fct_reviews
),

sellers AS (
    SELECT COUNT(DISTINCT seller_sk) AS active_sellers
    FROM fct_order_items
)

SELECT
    ROUND(r.total_revenue, 2)                                 AS total_revenue,
    r.total_orders,
    r.unique_customers,
    ROUND(r.total_revenue / NULLIF(r.total_orders, 0), 2)     AS avg_order_value,
    s.active_sellers,
    d.avg_delivery_days,
    d.late_delivery_pct,
    rv.avg_review_score,
    rv.total_reviews
FROM revenue r
CROSS JOIN delivery d
CROSS JOIN reviews rv
CROSS JOIN sellers s;


-- -----------------------------------------------------------------------
-- vw_exec_monthly_trend
-- Purpose: Monthly time series for revenue, orders, and customer growth.
-- Dashboard use: Line chart — "Business Performance Over Time"
-- -----------------------------------------------------------------------
CREATE OR REPLACE VIEW vw_exec_monthly_trend AS

WITH monthly AS (
    SELECT
        dd.year,
        dd.month,
        TRIM(dd.month_name)                                       AS month_name,
        TO_DATE(dd.year || '-' || LPAD(dd.month::TEXT, 2, '0') || '-01', 'YYYY-MM-DD') AS month_date,
        SUM(oi.price + oi.freight_value)                          AS revenue,
        COUNT(DISTINCT fo.order_sk)                               AS orders,
        COUNT(DISTINCT fo.customer_sk)                            AS unique_customers,
        ROUND(AVG(fr.review_score), 2)                            AS avg_review
    FROM fct_order_items oi
    INNER JOIN fct_orders fo ON oi.order_sk = fo.order_sk
    INNER JOIN dim_dates dd  ON fo.order_date_sk = dd.date_sk
    LEFT JOIN fct_reviews fr ON fo.order_sk = fr.order_sk
    WHERE fo.order_status = 'delivered'
    GROUP BY dd.year, dd.month, dd.month_name
)

SELECT
    month_date,
    year,
    month,
    month_name,
    ROUND(revenue, 2)                                              AS revenue,
    orders,
    unique_customers,
    avg_review,
    ROUND(revenue / NULLIF(orders, 0), 2)                          AS avg_order_value,
    -- MoM growth
    LAG(revenue) OVER (ORDER BY year, month)                       AS prev_month_revenue,
    ROUND(
        (revenue - LAG(revenue) OVER (ORDER BY year, month))
        / NULLIF(LAG(revenue) OVER (ORDER BY year, month), 0) * 100, 2
    )                                                               AS revenue_growth_pct,
    -- YTD cumulative
    SUM(revenue) OVER (
        PARTITION BY year ORDER BY month
        ROWS BETWEEN UNBOUNDED PRECEDING AND CURRENT ROW
    )                                                               AS ytd_revenue
FROM monthly
ORDER BY year, month;


-- -----------------------------------------------------------------------
-- vw_exec_category_mix
-- Purpose: Revenue and volume breakdown by product category.
-- Dashboard use: Horizontal bar chart or treemap — "Revenue by Category"
-- -----------------------------------------------------------------------
CREATE OR REPLACE VIEW vw_exec_category_mix AS

SELECT
    dp.category_name_english                                       AS category,
    COUNT(*)                                                      AS units_sold,
    COUNT(DISTINCT fo.order_sk)                                   AS order_count,
    ROUND(SUM(oi.price + oi.freight_value), 2)                    AS total_revenue,
    ROUND(AVG(oi.price), 2)                                       AS avg_unit_price,
    ROUND(AVG(fr.review_score), 2)                                AS avg_review,
    -- Revenue share
    ROUND(
        SUM(oi.price + oi.freight_value)
        / NULLIF(SUM(SUM(oi.price + oi.freight_value)) OVER (), 0) * 100, 2
    )                                                              AS revenue_share_pct,
    -- Cumulative share for Pareto
    ROUND(
        SUM(SUM(oi.price + oi.freight_value)) OVER (
            ORDER BY SUM(oi.price + oi.freight_value) DESC
            ROWS BETWEEN UNBOUNDED PRECEDING AND CURRENT ROW
        )
        / NULLIF(SUM(SUM(oi.price + oi.freight_value)) OVER (), 0) * 100, 2
    )                                                              AS cumulative_revenue_pct
FROM fct_order_items oi
INNER JOIN dim_products dp ON oi.product_sk = dp.product_sk
INNER JOIN fct_orders fo   ON oi.order_sk = fo.order_sk
LEFT JOIN fct_reviews fr   ON fo.order_sk = fr.order_sk
WHERE fo.order_status = 'delivered'
GROUP BY dp.category_name_english
ORDER BY total_revenue DESC;


-- -----------------------------------------------------------------------
-- vw_exec_geo_performance
-- Purpose: State-level performance combining revenue, delivery, and reviews.
-- Dashboard use: Choropleth map — "Performance by State"
-- -----------------------------------------------------------------------
CREATE OR REPLACE VIEW vw_exec_geo_performance AS

SELECT
    dc.customer_state                                              AS state,
    COUNT(DISTINCT fo.order_sk)                                   AS total_orders,
    COUNT(DISTINCT fo.customer_sk)                                AS unique_customers,
    ROUND(SUM(oi.price + oi.freight_value), 2)                    AS total_revenue,
    ROUND(AVG(oi.price + oi.freight_value), 2)                    AS avg_order_value,
    ROUND(AVG(fo.delivery_days), 1)                               AS avg_delivery_days,
    ROUND(
        COUNT(CASE WHEN fo.is_late THEN 1 END)::NUMERIC
        / NULLIF(COUNT(DISTINCT fo.order_sk), 0) * 100, 2
    )                                                              AS late_delivery_pct,
    ROUND(AVG(fr.review_score), 2)                                AS avg_review_score
FROM fct_orders fo
INNER JOIN dim_customers dc    ON fo.customer_sk = dc.customer_sk
INNER JOIN fct_order_items oi  ON fo.order_sk = oi.order_sk
LEFT JOIN fct_reviews fr       ON fo.order_sk = fr.order_sk
WHERE fo.order_status = 'delivered'
GROUP BY dc.customer_state
ORDER BY total_revenue DESC;


-- -----------------------------------------------------------------------
-- vw_exec_seller_health
-- Purpose: Seller-level health scorecard for marketplace operations team.
-- Dashboard use: Sortable table — "Seller Health Scorecard"
-- -----------------------------------------------------------------------
CREATE OR REPLACE VIEW vw_exec_seller_health AS

WITH seller_metrics AS (
    SELECT
        ds.seller_sk,
        ds.seller_id,
        ds.seller_city,
        ds.seller_state,
        COUNT(DISTINCT fo.order_sk)                                AS total_orders,
        ROUND(SUM(oi.price + oi.freight_value), 2)                AS total_revenue,
        ROUND(AVG(fr.review_score), 2)                            AS avg_review,
        ROUND(AVG(fo.delivery_days), 1)                           AS avg_delivery_days,
        COUNT(CASE WHEN fo.is_late THEN 1 END)                    AS late_orders,
        ROUND(
            COUNT(CASE WHEN fo.is_late THEN 1 END)::NUMERIC
            / NULLIF(COUNT(DISTINCT fo.order_sk), 0) * 100, 2
        )                                                          AS late_pct
    FROM dim_sellers ds
    INNER JOIN fct_order_items oi ON ds.seller_sk = oi.seller_sk
    INNER JOIN fct_orders fo      ON oi.order_sk = fo.order_sk
    LEFT JOIN fct_reviews fr      ON fo.order_sk = fr.order_sk
    WHERE fo.order_status = 'delivered'
    GROUP BY ds.seller_sk, ds.seller_id, ds.seller_city, ds.seller_state
)

SELECT
    seller_id,
    seller_city,
    seller_state,
    total_orders,
    total_revenue,
    avg_review,
    avg_delivery_days,
    late_orders,
    late_pct,
    -- Health classification
    CASE
        WHEN avg_review >= 4.0 AND late_pct <= 5   THEN 'Excellent'
        WHEN avg_review >= 3.5 AND late_pct <= 15   THEN 'Good'
        WHEN avg_review >= 3.0 AND late_pct <= 25   THEN 'Needs Attention'
        WHEN avg_review < 3.0  OR  late_pct > 25    THEN 'At Risk'
        ELSE 'Unclassified'
    END                                                            AS health_status,
    RANK() OVER (ORDER BY total_revenue DESC)                     AS revenue_rank
FROM seller_metrics
ORDER BY total_revenue DESC;


-- -----------------------------------------------------------------------
-- vw_exec_payment_breakdown
-- Purpose: Payment method distribution for finance team.
-- Dashboard use: Donut chart — "Revenue by Payment Method"
-- -----------------------------------------------------------------------
CREATE OR REPLACE VIEW vw_exec_payment_breakdown AS

SELECT
    fp.payment_type,
    COUNT(*)                                                       AS transaction_count,
    COUNT(DISTINCT fp.order_sk)                                   AS order_count,
    ROUND(SUM(fp.payment_value), 2)                               AS total_value,
    ROUND(AVG(fp.payment_value), 2)                               AS avg_value,
    ROUND(AVG(fp.payment_installments), 1)                        AS avg_installments,
    -- Share of total
    ROUND(
        SUM(fp.payment_value)
        / NULLIF(SUM(SUM(fp.payment_value)) OVER (), 0) * 100, 2
    )                                                              AS value_share_pct
FROM fct_payments fp
INNER JOIN fct_orders fo ON fp.order_sk = fo.order_sk
WHERE fo.order_status = 'delivered'
GROUP BY fp.payment_type
ORDER BY total_value DESC;
