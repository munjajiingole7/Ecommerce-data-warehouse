-- =============================================================================
-- 05_stg_orders.sql
-- Cleans raw_orders → fct_orders.
--
-- Steps:
--   1. Deduplicate on order_id.
--   2. Map customer_id → customer_unique_id → customer_sk.
--   3. Look up date surrogate keys from dim_dates.
--   4. Calculate delivery_days, estimated_days, and is_late.
--   5. Exclude orders with invalid (NULL) purchase timestamps.
-- =============================================================================

WITH deduped_orders AS (
    SELECT DISTINCT ON (o.order_id)
        o.order_id,
        c.customer_unique_id,
        o.order_status,
        o.order_purchase_timestamp,
        o.order_approved_at,
        o.order_delivered_carrier_date,
        o.order_delivered_customer_date,
        o.order_estimated_delivery_date
    FROM raw_orders o
    INNER JOIN raw_customers c ON o.customer_id = c.customer_id
    WHERE o.order_id IS NOT NULL
      AND o.order_purchase_timestamp IS NOT NULL
    ORDER BY o.order_id, o.order_purchase_timestamp DESC
),

with_keys AS (
    SELECT
        d.order_id,
        dc.customer_sk,
        d.order_status,
        d.order_purchase_timestamp,
        d.order_delivered_customer_date,
        d.order_estimated_delivery_date,

        -- Date surrogate keys
        dd_purchase.date_sk   AS order_date_sk,
        dd_approved.date_sk   AS approved_date_sk,
        dd_delivered.date_sk  AS delivered_date_sk,
        dd_estimated.date_sk  AS estimated_date_sk,

        -- Delivery metrics
        CASE
            WHEN d.order_delivered_customer_date IS NOT NULL THEN
                EXTRACT(DAY FROM d.order_delivered_customer_date - d.order_purchase_timestamp)::INT
        END AS delivery_days,

        CASE
            WHEN d.order_estimated_delivery_date IS NOT NULL THEN
                EXTRACT(DAY FROM d.order_estimated_delivery_date - d.order_purchase_timestamp)::INT
        END AS estimated_days,

        CASE
            WHEN d.order_delivered_customer_date IS NOT NULL
                 AND d.order_estimated_delivery_date IS NOT NULL THEN
                d.order_delivered_customer_date > d.order_estimated_delivery_date
            ELSE NULL
        END AS is_late

    FROM deduped_orders d
    INNER JOIN dim_customers dc
        ON d.customer_unique_id = dc.customer_unique_id
    LEFT JOIN dim_dates dd_purchase
        ON dd_purchase.full_date = d.order_purchase_timestamp::DATE
    LEFT JOIN dim_dates dd_approved
        ON dd_approved.full_date = d.order_approved_at::DATE
    LEFT JOIN dim_dates dd_delivered
        ON dd_delivered.full_date = d.order_delivered_customer_date::DATE
    LEFT JOIN dim_dates dd_estimated
        ON dd_estimated.full_date = d.order_estimated_delivery_date::DATE
)

INSERT INTO fct_orders (
    order_id, customer_sk, order_date_sk, approved_date_sk,
    delivered_date_sk, estimated_date_sk, order_status,
    purchase_timestamp, delivered_timestamp, estimated_delivery,
    delivery_days, estimated_days, is_late
)
SELECT
    order_id, customer_sk, order_date_sk, approved_date_sk,
    delivered_date_sk, estimated_date_sk, order_status,
    order_purchase_timestamp, order_delivered_customer_date, order_estimated_delivery_date,
    delivery_days, estimated_days, is_late
FROM with_keys
ON CONFLICT (order_id) DO NOTHING;
