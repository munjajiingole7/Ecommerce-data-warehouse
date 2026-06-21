-- =============================================================================
-- Simple Customer Analytics SQL (Interview Ready)
-- =============================================================================


-- -----------------------------------------------------------------------
-- 1. New vs Repeat Customers (Monthly)
-- -----------------------------------------------------------------------
WITH first_purchase AS (
    SELECT
        customer_sk,
        MIN(purchase_timestamp) AS first_order_date
    FROM fct_orders
    WHERE order_status = 'delivered'
    GROUP BY customer_sk
)

SELECT
    dd.year,
    dd.month,
    COUNT(CASE WHEN fo.purchase_timestamp = fp.first_order_date THEN 1 END) AS new_customers,
    COUNT(CASE WHEN fo.purchase_timestamp <> fp.first_order_date THEN 1 END) AS repeat_customers,
    COUNT(*) AS total_orders
FROM fct_orders fo
INNER JOIN first_purchase fp 
    ON fo.customer_sk = fp.customer_sk
INNER JOIN dim_dates dd 
    ON fo.order_date_sk = dd.date_sk
WHERE fo.order_status = 'delivered'
GROUP BY dd.year, dd.month
ORDER BY dd.year, dd.month;


-- -----------------------------------------------------------------------
-- 2. Customer Lifetime Value (CLV - Simple)
-- -----------------------------------------------------------------------
SELECT
    dc.customer_unique_id,
    dc.customer_city,
    COUNT(DISTINCT fo.order_sk) AS total_orders,
    SUM(oi.price + oi.freight_value) AS lifetime_value,
    ROUND(
        SUM(oi.price + oi.freight_value) / NULLIF(COUNT(DISTINCT fo.order_sk), 0),
        2
    ) AS avg_order_value
FROM dim_customers dc
INNER JOIN fct_orders fo 
    ON dc.customer_sk = fo.customer_sk
INNER JOIN fct_order_items oi 
    ON fo.order_sk = oi.order_sk
WHERE fo.order_status = 'delivered'
GROUP BY dc.customer_unique_id, dc.customer_city
ORDER BY lifetime_value DESC
LIMIT 20;


-- -----------------------------------------------------------------------
-- 3. Simple Customer Segmentation (RFM Basic)
-- -----------------------------------------------------------------------
SELECT
    dc.customer_unique_id,
    COUNT(DISTINCT fo.order_sk) AS frequency,
    SUM(oi.price + oi.freight_value) AS monetary,
    MAX(fo.purchase_timestamp) AS last_purchase,

    CASE
        WHEN COUNT(DISTINCT fo.order_sk) >= 5 
             AND SUM(oi.price + oi.freight_value) >= 5000
        THEN 'High Value Customer'

        WHEN COUNT(DISTINCT fo.order_sk) BETWEEN 2 AND 4
        THEN 'Regular Customer'

        WHEN COUNT(DISTINCT fo.order_sk) = 1
        THEN 'New Customer'

        ELSE 'Low Activity'
    END AS customer_segment

FROM dim_customers dc
INNER JOIN fct_orders fo 
    ON dc.customer_sk = fo.customer_sk
INNER JOIN fct_order_items oi 
    ON fo.order_sk = oi.order_sk
WHERE fo.order_status = 'delivered'
GROUP BY dc.customer_unique_id
ORDER BY monetary DESC;


-- -----------------------------------------------------------------------
-- 4. Customer Cohort (Simple Version)
-- -----------------------------------------------------------------------
WITH cohort AS (
    SELECT
        customer_sk,
        DATE_TRUNC('month', MIN(purchase_timestamp)) AS cohort_month
    FROM fct_orders
    WHERE order_status = 'delivered'
    GROUP BY customer_sk
)

SELECT
    c.cohort_month,
    DATE_TRUNC('month', fo.purchase_timestamp) AS activity_month,
    COUNT(DISTINCT fo.customer_sk) AS active_customers
FROM fct_orders fo
INNER JOIN cohort c 
    ON fo.customer_sk = c.customer_sk
WHERE fo.order_status = 'delivered'
GROUP BY c.cohort_month, DATE_TRUNC('month', fo.purchase_timestamp)
ORDER BY c.cohort_month, activity_month;
