-- =============================================================================
-- Simple Delivery Analytics SQL (Interview Ready)
-- =============================================================================


-- -----------------------------------------------------------------------
-- 1. Overall Delivery Performance
-- -----------------------------------------------------------------------
SELECT
    COUNT(*) AS total_delivered_orders,
    AVG(delivery_days) AS avg_delivery_days,
    AVG(estimated_days) AS avg_estimated_days,
    COUNT(CASE WHEN is_late = TRUE THEN 1 END) AS late_orders,
    ROUND(
        COUNT(CASE WHEN is_late = TRUE THEN 1 END) * 100.0
        / COUNT(*), 2
    ) AS late_percentage
FROM fct_orders
WHERE order_status = 'delivered'
  AND delivery_days IS NOT NULL;


-- -----------------------------------------------------------------------
-- 2. Monthly Delivery Performance Trend
-- -----------------------------------------------------------------------
SELECT
    dd.year,
    dd.month,
    AVG(fo.delivery_days) AS avg_delivery_days,
    COUNT(*) AS total_orders,
    ROUND(
        COUNT(CASE WHEN fo.is_late = TRUE THEN 1 END) * 100.0
        / COUNT(*), 2
    ) AS late_percentage
FROM fct_orders fo
INNER JOIN dim_dates dd 
    ON fo.order_date_sk = dd.date_sk
WHERE fo.order_status = 'delivered'
  AND fo.delivery_days IS NOT NULL
GROUP BY dd.year, dd.month
ORDER BY dd.year, dd.month;


-- -----------------------------------------------------------------------
-- 3. State-wise Delivery Performance
-- -----------------------------------------------------------------------
SELECT
    dc.customer_state AS state,
    COUNT(*) AS total_orders,
    AVG(fo.delivery_days) AS avg_delivery_days,
    AVG(fo.estimated_days) AS avg_estimated_days,
    ROUND(
        COUNT(CASE WHEN fo.is_late = TRUE THEN 1 END) * 100.0
        / COUNT(*), 2
    ) AS late_percentage
FROM fct_orders fo
INNER JOIN dim_customers dc 
    ON fo.customer_sk = dc.customer_sk
WHERE fo.order_status = 'delivered'
  AND fo.delivery_days IS NOT NULL
GROUP BY dc.customer_state
HAVING COUNT(*) >= 50
ORDER BY avg_delivery_days ASC;


-- -----------------------------------------------------------------------
-- 4. Weekend vs Weekday Delivery Comparison
-- -----------------------------------------------------------------------
SELECT
    CASE 
        WHEN dd.is_weekend = TRUE THEN 'Weekend'
        ELSE 'Weekday'
    END AS day_type,
    COUNT(*) AS total_orders,
    AVG(fo.delivery_days) AS avg_delivery_days,
    ROUND(
        COUNT(CASE WHEN fo.is_late = TRUE THEN 1 END) * 100.0
        / COUNT(*), 2
    ) AS late_percentage
FROM fct_orders fo
INNER JOIN dim_dates dd 
    ON fo.order_date_sk = dd.date_sk
WHERE fo.order_status = 'delivered'
  AND fo.delivery_days IS NOT NULL
GROUP BY CASE 
        WHEN dd.is_weekend = TRUE THEN 'Weekend'
        ELSE 'Weekday'
    END;
