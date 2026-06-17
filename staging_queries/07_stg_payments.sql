-- =============================================================================
-- 07_stg_payments.sql
-- Cleans raw_order_payments → fct_payments.
--
-- Steps:
--   1. Reject rows with payment_value <= 0.
--   2. Standardise payment_type to lowercase.
--   3. Default installments to 1 when NULL or 0.
-- =============================================================================

INSERT INTO fct_payments (
    order_sk, payment_sequential, payment_type,
    payment_installments, payment_value
)
SELECT
    fo.order_sk,
    op.payment_sequential,
    LOWER(TRIM(op.payment_type))                                     AS payment_type,
    CASE WHEN COALESCE(op.payment_installments, 0) < 1 THEN 1
         ELSE op.payment_installments END                            AS payment_installments,
    op.payment_value
FROM raw_order_payments op
INNER JOIN fct_orders fo ON op.order_id = fo.order_id
WHERE op.payment_value > 0
  AND op.payment_type IS NOT NULL;
