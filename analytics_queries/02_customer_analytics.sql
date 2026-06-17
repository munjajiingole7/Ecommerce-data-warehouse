-- =============================================================================
-- 02_customer_analytics.sql
-- Customer analytics demonstrating:
--   Multi-level CTEs, Window Functions (ROW_NUMBER, DENSE_RANK, LEAD),
--   LEFT JOIN, CASE WHEN segmentation
-- =============================================================================


-- -----------------------------------------------------------------------
-- B1. New vs Repeat Customers by Month
-- -----------------------------------------------------------------------
WITH first_purchase AS (
    -- Identify each customer's first order date
    SELECT
        customer_sk,
        MIN(purchase_timestamp) AS first_order_date
    FROM fct_orders
    WHERE order_status = 'delivered'
    GROUP BY customer_sk
),

order_classification AS (
    SELECT
        fo.customer_sk,
        fo.purchase_timestamp,
        dd.year,
        dd.month,
        CASE
            WHEN fo.purchase_timestamp = fp.first_order_date THEN 'new'
            ELSE 'repeat'
        END AS customer_type
    FROM fct_orders fo
    INNER JOIN first_purchase fp ON fo.customer_sk = fp.customer_sk
    INNER JOIN dim_dates dd      ON fo.order_date_sk = dd.date_sk
    WHERE fo.order_status = 'delivered'
)

SELECT
    year,
    month,
    COUNT(CASE WHEN customer_type = 'new'    THEN 1 END) AS new_customers,
    COUNT(CASE WHEN customer_type = 'repeat' THEN 1 END) AS repeat_customers,
    COUNT(*)                                              AS total_orders,
    ROUND(
        COUNT(CASE WHEN customer_type = 'repeat' THEN 1 END)::NUMERIC
        / NULLIF(COUNT(*), 0) * 100, 2
    )                                                     AS repeat_rate_pct
FROM order_classification
GROUP BY year, month
ORDER BY year, month;


-- -----------------------------------------------------------------------
-- B2. Approximate Customer Lifetime Value (CLV)
-- -----------------------------------------------------------------------
WITH customer_metrics AS (
    SELECT
        dc.customer_sk,
        dc.customer_unique_id,
        dc.customer_city,
        dc.customer_state,
        COUNT(DISTINCT fo.order_sk)                     AS total_orders,
        SUM(oi.price + oi.freight_value)                AS total_spend,
        MIN(fo.purchase_timestamp)                      AS first_order,
        MAX(fo.purchase_timestamp)                      AS last_order,
        AVG(fr.review_score)                            AS avg_review_score
    FROM dim_customers dc
    INNER JOIN fct_orders fo       ON dc.customer_sk = fo.customer_sk
    INNER JOIN fct_order_items oi  ON fo.order_sk = oi.order_sk
    LEFT JOIN fct_reviews fr       ON fo.order_sk = fr.order_sk
    WHERE fo.order_status = 'delivered'
    GROUP BY dc.customer_sk, dc.customer_unique_id, dc.customer_city, dc.customer_state
)

SELECT
    customer_unique_id,
    customer_city,
    customer_state,
    total_orders,
    ROUND(total_spend, 2)                                            AS lifetime_value,
    ROUND(total_spend / NULLIF(total_orders, 0), 2)                  AS avg_order_value,
    ROUND(avg_review_score, 2)                                       AS avg_review,
    first_order::DATE                                                AS first_purchase,
    last_order::DATE                                                 AS last_purchase,
    DENSE_RANK() OVER (ORDER BY total_spend DESC)                    AS clv_rank
FROM customer_metrics
ORDER BY lifetime_value DESC
LIMIT 50;


-- -----------------------------------------------------------------------
-- B3. RFM-Style Customer Segmentation
--     Recency / Frequency / Monetary → segmented via CASE WHEN
-- -----------------------------------------------------------------------
WITH rfm_base AS (
    SELECT
        dc.customer_sk,
        dc.customer_unique_id,
        -- Recency: days since last order (relative to max date in dataset)
        EXTRACT(DAY FROM (
            (SELECT MAX(purchase_timestamp) FROM fct_orders)
            - MAX(fo.purchase_timestamp)
        ))::INT                                                 AS recency_days,
        -- Frequency
        COUNT(DISTINCT fo.order_sk)                             AS frequency,
        -- Monetary
        COALESCE(SUM(oi.price + oi.freight_value), 0)          AS monetary
    FROM dim_customers dc
    INNER JOIN fct_orders fo       ON dc.customer_sk = fo.customer_sk
    INNER JOIN fct_order_items oi  ON fo.order_sk = oi.order_sk
    WHERE fo.order_status = 'delivered'
    GROUP BY dc.customer_sk, dc.customer_unique_id
),

rfm_scores AS (
    SELECT
        *,
        NTILE(5) OVER (ORDER BY recency_days DESC)   AS r_score,  -- lower recency = better
        NTILE(5) OVER (ORDER BY frequency ASC)        AS f_score,
        NTILE(5) OVER (ORDER BY monetary ASC)         AS m_score
    FROM rfm_base
)

SELECT
    customer_unique_id,
    recency_days,
    frequency,
    ROUND(monetary, 2)                                    AS monetary,
    r_score,
    f_score,
    m_score,
    (r_score + f_score + m_score)                         AS rfm_total,
    CASE
        WHEN r_score >= 4 AND f_score >= 4 AND m_score >= 4 THEN 'Champions'
        WHEN r_score >= 3 AND f_score >= 3                  THEN 'Loyal Customers'
        WHEN r_score >= 4 AND f_score <= 2                  THEN 'New Customers'
        WHEN r_score <= 2 AND f_score >= 3                  THEN 'At Risk'
        WHEN r_score <= 2 AND f_score <= 2 AND m_score >= 3 THEN 'Big Spenders Leaving'
        WHEN r_score <= 2 AND f_score <= 2                  THEN 'Lost'
        ELSE 'Others'
    END AS customer_segment
FROM rfm_scores
ORDER BY rfm_total DESC;


-- -----------------------------------------------------------------------
-- B4. Customer Cohort Retention (Month of First Purchase)
-- -----------------------------------------------------------------------
WITH cohort AS (
    SELECT
        fo.customer_sk,
        DATE_TRUNC('month', MIN(fo.purchase_timestamp))::DATE AS cohort_month
    FROM fct_orders fo
    WHERE fo.order_status = 'delivered'
    GROUP BY fo.customer_sk
),

activity AS (
    SELECT
        c.cohort_month,
        DATE_TRUNC('month', fo.purchase_timestamp)::DATE      AS activity_month,
        COUNT(DISTINCT fo.customer_sk)                        AS active_customers
    FROM fct_orders fo
    INNER JOIN cohort c ON fo.customer_sk = c.customer_sk
    WHERE fo.order_status = 'delivered'
    GROUP BY c.cohort_month, DATE_TRUNC('month', fo.purchase_timestamp)::DATE
)

SELECT
    cohort_month,
    activity_month,
    (EXTRACT(YEAR FROM activity_month) - EXTRACT(YEAR FROM cohort_month)) * 12
        + (EXTRACT(MONTH FROM activity_month) - EXTRACT(MONTH FROM cohort_month))
                                                               AS months_since_first,
    active_customers
FROM activity
ORDER BY cohort_month, activity_month;
