-- =============================================================================
-- 06_payment_analysis.sql
-- Payment analytics demonstrating:
--   GROUP BY + HAVING, SUM OVER, conditional aggregation
-- =============================================================================


-- -----------------------------------------------------------------------
-- F1. Payment Method Distribution
-- -----------------------------------------------------------------------
SELECT
    fp.payment_type,
    COUNT(*)                                                       AS payment_count,
    COUNT(DISTINCT fp.order_sk)                                    AS order_count,
    ROUND(SUM(fp.payment_value), 2)                                AS total_value,
    ROUND(AVG(fp.payment_value), 2)                                AS avg_value,
    ROUND(
        COUNT(*)::NUMERIC / SUM(COUNT(*)) OVER () * 100, 2
    )                                                               AS pct_of_transactions,
    ROUND(
        SUM(fp.payment_value) / SUM(SUM(fp.payment_value)) OVER () * 100, 2
    )                                                               AS pct_of_revenue
FROM fct_payments fp
INNER JOIN fct_orders fo ON fp.order_sk = fo.order_sk
WHERE fo.order_status = 'delivered'
GROUP BY fp.payment_type
ORDER BY total_value DESC;


-- -----------------------------------------------------------------------
-- F2. Installment Behaviour Analysis
-- -----------------------------------------------------------------------
SELECT
    payment_installments                              AS installments,
    COUNT(*)                                          AS transactions,
    ROUND(AVG(payment_value), 2)                      AS avg_payment_value,
    ROUND(SUM(payment_value), 2)                      AS total_value,
    ROUND(
        COUNT(*)::NUMERIC / SUM(COUNT(*)) OVER () * 100, 2
    )                                                  AS pct_of_transactions
FROM fct_payments
WHERE payment_type = 'credit_card'
GROUP BY payment_installments
HAVING COUNT(*) >= 5
ORDER BY payment_installments;


-- -----------------------------------------------------------------------
-- F3. Average Order Value (AOV) Trend by Month
-- -----------------------------------------------------------------------
WITH order_totals AS (
    SELECT
        fo.order_sk,
        dd.year,
        dd.month,
        SUM(oi.price + oi.freight_value) AS order_total
    FROM fct_orders fo
    INNER JOIN fct_order_items oi ON fo.order_sk = oi.order_sk
    INNER JOIN dim_dates dd       ON fo.order_date_sk = dd.date_sk
    WHERE fo.order_status = 'delivered'
    GROUP BY fo.order_sk, dd.year, dd.month
)

SELECT
    year,
    month,
    COUNT(*)                                            AS orders,
    ROUND(AVG(order_total), 2)                          AS avg_order_value,
    ROUND(
        PERCENTILE_CONT(0.5) WITHIN GROUP (ORDER BY order_total), 2
    )                                                    AS median_order_value,
    ROUND(SUM(order_total), 2)                          AS total_revenue
FROM order_totals
GROUP BY year, month
ORDER BY year, month;


-- -----------------------------------------------------------------------
-- F4. Payment Methods Used Together (multi-method orders)
-- -----------------------------------------------------------------------
WITH multi_payment_orders AS (
    SELECT
        order_sk,
        COUNT(DISTINCT payment_type) AS method_count
    FROM fct_payments
    GROUP BY order_sk
    HAVING COUNT(DISTINCT payment_type) > 1
)

SELECT
    fp.payment_type,
    COUNT(DISTINCT fp.order_sk)                                  AS orders_used,
    ROUND(SUM(fp.payment_value), 2)                              AS total_value,
    ROUND(AVG(fp.payment_value), 2)                              AS avg_value
FROM fct_payments fp
INNER JOIN multi_payment_orders mpo ON fp.order_sk = mpo.order_sk
GROUP BY fp.payment_type
ORDER BY orders_used DESC;
