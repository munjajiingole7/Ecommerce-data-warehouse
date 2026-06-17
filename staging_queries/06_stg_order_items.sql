-- =============================================================================
-- 06_stg_order_items.sql
-- Cleans raw_order_items → fct_order_items.
--
-- Steps:
--   1. Validate positive price and freight.
--   2. Look up surrogate keys for order, product, seller.
--   3. Skip items whose parent order or referenced product/seller is missing.
-- =============================================================================

INSERT INTO fct_order_items (
    order_sk, product_sk, seller_sk,
    order_item_id, price, freight_value, shipping_limit
)
SELECT
    fo.order_sk,
    dp.product_sk,
    ds.seller_sk,
    oi.order_item_id,
    CASE WHEN oi.price < 0 THEN 0 ELSE COALESCE(oi.price, 0) END,
    CASE WHEN oi.freight_value < 0 THEN 0 ELSE COALESCE(oi.freight_value, 0) END,
    oi.shipping_limit_date
FROM raw_order_items oi
INNER JOIN fct_orders fo   ON oi.order_id  = fo.order_id
INNER JOIN dim_products dp ON oi.product_id = dp.product_id
INNER JOIN dim_sellers ds  ON oi.seller_id  = ds.seller_id
WHERE oi.order_id IS NOT NULL;
