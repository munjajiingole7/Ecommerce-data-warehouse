-- =============================================================================
-- 05_delivery_analysis.sql
-- Delivery analytics demonstrating:
--   AVG OVER, LEAD, state-wise aggregation, percentile analysis
-- =============================================================================


-- -----------------------------------------------------------------------
-- E1. Overall Delivery Performance Summary
-- -----------------------------------------------------------------------
SELECT
    COUNT(*)                                                       AS total_delivered,
    ROUND(AVG(delivery_days), 1)                                   AS avg_delivery_days,
    ROUND(AVG(estimated_days), 1)                                  AS avg_estimated_days,
    PERCENTILE_CONT(0.5) WITHIN GROUP (ORDER BY delivery_days)     AS median_delivery_days,
    PERCENTILE_CONT(0.95) WITHIN GROUP (ORDER BY delivery_days)    AS p95_delivery_days,
    COUNT(CASE WHEN is_late THEN 1 END)                            AS late_deliveries,
    ROUND(
        COUNT(CASE WHEN is_late THEN 1 END)::NUMERIC / NULLIF(COUNT(*), 0) * 100, 2
    )                                                               AS late_pct
FROM fct_orders
WHERE order_status = 'delivered'
  AND delivery_days IS NOT NULL;


-- -----------------------------------------------------------------------
-- E2. Monthly Delivery Performance Trend (with LEAD for next-month comparison)
-- -----------------------------------------------------------------------
WITH monthly_delivery AS (
    SELECT
        dd.year,
        dd.month,
        ROUND(AVG(fo.delivery_days), 1)                             AS avg_delivery_days,
        ROUND(
            COUNT(CASE WHEN fo.is_late THEN 1 END)::NUMERIC
            / NULLIF(COUNT(*), 0) * 100, 2
        )                                                            AS late_pct,
        COUNT(*)                                                    AS orders_delivered
    FROM fct_orders fo
    INNER JOIN dim_dates dd ON fo.order_date_sk = dd.date_sk
    WHERE fo.order_status = 'delivered'
      AND fo.delivery_days IS NOT NULL
    GROUP BY dd.year, dd.month
)

SELECT
    year,
    month,
    avg_delivery_days,
    late_pct,
    orders_delivered,
    -- What will next month look like?
    LEAD(avg_delivery_days) OVER (ORDER BY year, month) AS next_month_avg_days,
    LEAD(late_pct) OVER (ORDER BY year, month)          AS next_month_late_pct,
    -- Running average
    ROUND(
        AVG(avg_delivery_days) OVER (
            ORDER BY year, month
            ROWS BETWEEN 2 PRECEDING AND CURRENT ROW
        ), 1
    )                                                    AS rolling_3mo_avg
FROM monthly_delivery
ORDER BY year, month;


-- -----------------------------------------------------------------------
-- E3. State-wise Delivery Performance
-- -----------------------------------------------------------------------
SELECT
    dc.customer_state                                               AS state,
    COUNT(*)                                                       AS orders,
    ROUND(AVG(fo.delivery_days), 1)                                AS avg_delivery_days,
    ROUND(AVG(fo.estimated_days), 1)                               AS avg_estimated_days,
    ROUND(AVG(fo.delivery_days) - AVG(fo.estimated_days), 1)       AS avg_delay_vs_estimate,
    ROUND(
        COUNT(CASE WHEN fo.is_late THEN 1 END)::NUMERIC
        / NULLIF(COUNT(*), 0) * 100, 2
    )                                                               AS late_pct,
    RANK() OVER (ORDER BY AVG(fo.delivery_days) ASC)               AS speed_rank
FROM fct_orders fo
INNER JOIN dim_customers dc ON fo.customer_sk = dc.customer_sk
WHERE fo.order_status = 'delivered'
  AND fo.delivery_days IS NOT NULL
GROUP BY dc.customer_state
HAVING COUNT(*) >= 50
ORDER BY avg_delivery_days ASC;


-- -----------------------------------------------------------------------
-- E4. Weekend vs Weekday Delivery Performance
-- -----------------------------------------------------------------------
SELECT
    CASE WHEN dd.is_weekend THEN 'Weekend' ELSE 'Weekday' END     AS order_day_type,
    COUNT(*)                                                       AS orders,
    ROUND(AVG(fo.delivery_days), 1)                                AS avg_delivery_days,
    ROUND(
        COUNT(CASE WHEN fo.is_late THEN 1 END)::NUMERIC
        / NULLIF(COUNT(*), 0) * 100, 2
    )                                                               AS late_pct
FROM fct_orders fo
INNER JOIN dim_dates dd ON fo.order_date_sk = dd.date_sk
WHERE fo.order_status = 'delivered'
  AND fo.delivery_days IS NOT NULL
GROUP BY CASE WHEN dd.is_weekend THEN 'Weekend' ELSE 'Weekday' END;
