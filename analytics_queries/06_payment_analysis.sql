-- =============================================================================
-- Simple Payment Analytics SQL (Interview Ready)
-- =============================================================================


-- -----------------------------------------------------------------------
-- 1. Payment Method Distribution
-- -----------------------------------------------------------------------
SELECT
    fp.payment_type,
    COUNT(*) AS total_transactions,
    COUNT(DISTINCT fp.order_sk) AS total_orders,
    SUM(fp.payment_value) AS total_revenue,
    AVG(fp.payment_value) AS avg_payment_value
FROM fct_payments fp
INNER JOIN fct_orders fo 
    ON fp.order_sk = fo.order_sk
WHERE fo.order_status = 'delivered'
GROUP BY fp.payment_type
ORDER BY total_revenue DESC;


-- -----------------------------------------------------------------------
-- 2. Installment Behavior (Credit Card Only)
-- -----------------------------------------------------------------------
SELECT
    payment_installments AS installments,
    COUNT(*) AS total_transactions,
    AVG(payment_value) AS avg_payment_value,
    SUM(payment_value) AS total_value
FROM fct_payments
WHERE payment_type = 'credit_card'
GROUP BY payment_installments
HAVING COUNT(*) >= 5
ORDER BY payment_installments;


-- -----------------------------------------------------------------------
-- 3. Monthly Average Order Value (AOV Trend)
-- -----------------------------------------------------------------------
SELECT
    dd.year,
    dd.month,
    COUNT(DISTINCT fo.order_sk) AS total_orders,
    AVG(oi.price + oi.freight_value) AS avg_order_value,
    SUM(oi.price + oi.freight_value) AS total_revenue
FROM fct_orders fo
INNER JOIN fct_order_items oi 
    ON fo.order_sk = oi.order_sk
INNER JOIN dim_dates dd 
    ON fo.order_date_sk = dd.date_sk
WHERE fo.order_status = 'delivered'
GROUP BY dd.year, dd.month
ORDER BY dd.year, dd.month;


-- -----------------------------------------------------------------------
-- 4. Orders with Multiple Payment Methods
-- -----------------------------------------------------------------------
WITH multi_payment_orders AS (
    SELECT
        order_sk
    FROM fct_payments
    GROUP BY order_sk
    HAVING COUNT(DISTINCT payment_type) > 1
)

SELECT
    fp.payment_type,
    COUNT(DISTINCT fp.order_sk) AS orders_count,
    SUM(fp.payment_value) AS total_value,
    AVG(fp.payment_value) AS avg_value
FROM fct_payments fp
INNER JOIN multi_payment_orders mpo 
    ON fp.order_sk = mpo.order_sk
GROUP BY fp.payment_type
ORDER BY orders_count DESC;
