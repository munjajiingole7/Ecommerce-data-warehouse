-- =============================================================================
-- 01_revenue_analysis.sql
-- Revenue analytics queries demonstrating:
--   JOINs (INNER, LEFT, multi-table), GROUP BY, HAVING, ORDER BY,
--   CTEs, Window Functions (SUM OVER, LAG, RANK)
-- =============================================================================


-- -----------------------------------------------------------------------
-- A1. Total Revenue (all delivered orders)
-- -----------------------------------------------------------------------
SELECT
    SUM(oi.price)                           AS total_product_revenue,
    SUM(oi.freight_value)                   AS total_freight_revenue,
    SUM(oi.price + oi.freight_value)        AS total_revenue,
    COUNT(DISTINCT fo.order_id)             AS total_orders
FROM fct_order_items oi
INNER JOIN fct_orders fo ON oi.order_sk = fo.order_sk
WHERE fo.order_status = 'delivered';


-- -----------------------------------------------------------------------
-- A2. Monthly Revenue Trend with Month-over-Month Growth (CTE + LAG)
-- -----------------------------------------------------------------------
WITH monthly_revenue AS (
    SELECT
        dd.year,
        dd.month,
        dd.month_name,
        SUM(oi.price + oi.freight_value)    AS revenue,
        COUNT(DISTINCT fo.order_sk)         AS order_count
    FROM fct_order_items oi
    INNER JOIN fct_orders fo ON oi.order_sk = fo.order_sk
    INNER JOIN dim_dates dd  ON fo.order_date_sk = dd.date_sk
    WHERE fo.order_status = 'delivered'
    GROUP BY dd.year, dd.month, dd.month_name
)

SELECT
    year,
    month,
    TRIM(month_name)                                              AS month_name,
    revenue,
    order_count,
    LAG(revenue) OVER (ORDER BY year, month)                      AS prev_month_revenue,
    ROUND(
        (revenue - LAG(revenue) OVER (ORDER BY year, month))
        / NULLIF(LAG(revenue) OVER (ORDER BY year, month), 0) * 100,
        2
    )                                                              AS mom_growth_pct,
    SUM(revenue) OVER (
        PARTITION BY year ORDER BY month
        ROWS BETWEEN UNBOUNDED PRECEDING AND CURRENT ROW
    )                                                              AS ytd_revenue
FROM monthly_revenue
ORDER BY year, month;


-- -----------------------------------------------------------------------
-- A3. Revenue by Product Category (TOP 15)
-- -----------------------------------------------------------------------
SELECT
    dp.category_name_english                         AS category,
    SUM(oi.price)                                    AS product_revenue,
    SUM(oi.freight_value)                            AS freight_revenue,
    SUM(oi.price + oi.freight_value)                 AS total_revenue,
    COUNT(*)                                         AS items_sold,
    ROUND(AVG(oi.price), 2)                          AS avg_price,
    RANK() OVER (ORDER BY SUM(oi.price + oi.freight_value) DESC) AS revenue_rank
FROM fct_order_items oi
INNER JOIN dim_products dp ON oi.product_sk = dp.product_sk
INNER JOIN fct_orders fo   ON oi.order_sk = fo.order_sk
WHERE fo.order_status = 'delivered'
GROUP BY dp.category_name_english
HAVING SUM(oi.price + oi.freight_value) > 0
ORDER BY total_revenue DESC
LIMIT 15;


-- -----------------------------------------------------------------------
-- A4. Top 20 Sellers by Revenue with Cumulative Share
-- -----------------------------------------------------------------------
WITH seller_revenue AS (
    SELECT
        ds.seller_id,
        ds.seller_city,
        ds.seller_state,
        SUM(oi.price + oi.freight_value)             AS total_revenue,
        COUNT(DISTINCT fo.order_sk)                  AS total_orders,
        COUNT(*)                                     AS items_sold
    FROM fct_order_items oi
    INNER JOIN dim_sellers ds ON oi.seller_sk = ds.seller_sk
    INNER JOIN fct_orders fo  ON oi.order_sk = fo.order_sk
    WHERE fo.order_status = 'delivered'
    GROUP BY ds.seller_id, ds.seller_city, ds.seller_state
),

ranked AS (
    SELECT
        *,
        RANK() OVER (ORDER BY total_revenue DESC)                AS revenue_rank,
        SUM(total_revenue) OVER ()                               AS grand_total,
        SUM(total_revenue) OVER (
            ORDER BY total_revenue DESC
            ROWS BETWEEN UNBOUNDED PRECEDING AND CURRENT ROW
        )                                                         AS cumulative_revenue
    FROM seller_revenue
)

SELECT
    revenue_rank,
    seller_id,
    seller_city,
    seller_state,
    total_revenue,
    total_orders,
    items_sold,
    ROUND(total_revenue / grand_total * 100, 2)      AS pct_of_total,
    ROUND(cumulative_revenue / grand_total * 100, 2)  AS cumulative_pct
FROM ranked
WHERE revenue_rank <= 20
ORDER BY revenue_rank;


-- -----------------------------------------------------------------------
-- A5. Quarterly Revenue Pivot (CTE + conditional aggregation)
-- -----------------------------------------------------------------------
WITH quarterly AS (
    SELECT
        dd.year,
        dd.quarter,
        SUM(oi.price + oi.freight_value) AS revenue
    FROM fct_order_items oi
    INNER JOIN fct_orders fo ON oi.order_sk = fo.order_sk
    INNER JOIN dim_dates dd  ON fo.order_date_sk = dd.date_sk
    WHERE fo.order_status = 'delivered'
    GROUP BY dd.year, dd.quarter
)

SELECT
    year,
    SUM(CASE WHEN quarter = 1 THEN revenue ELSE 0 END) AS q1_revenue,
    SUM(CASE WHEN quarter = 2 THEN revenue ELSE 0 END) AS q2_revenue,
    SUM(CASE WHEN quarter = 3 THEN revenue ELSE 0 END) AS q3_revenue,
    SUM(CASE WHEN quarter = 4 THEN revenue ELSE 0 END) AS q4_revenue,
    SUM(revenue)                                         AS annual_revenue
FROM quarterly
GROUP BY year
ORDER BY year;
