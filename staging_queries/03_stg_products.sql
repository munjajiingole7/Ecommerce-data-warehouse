-- =============================================================================
-- 03_stg_products.sql
-- Cleans raw_products, joins raw_category_translation → dim_products.
--
-- Steps:
--   1. Deduplicate on product_id.
--   2. Join English category names.
--   3. Replace NULLs in measurements with 0.
--   4. Mark missing categories as 'other'.
-- =============================================================================

WITH cleaned_products AS (
    SELECT DISTINCT ON (p.product_id)
        p.product_id,
        COALESCE(LOWER(TRIM(p.product_category_name)), 'other')  AS category_name,
        COALESCE(LOWER(TRIM(ct.product_category_name_english)),
                 LOWER(TRIM(p.product_category_name)),
                 'other')                                         AS category_name_english,
        COALESCE(p.product_weight_g, 0)                           AS product_weight_g,
        COALESCE(p.product_length_cm, 0)                          AS product_length_cm,
        COALESCE(p.product_height_cm, 0)                          AS product_height_cm,
        COALESCE(p.product_width_cm, 0)                           AS product_width_cm,
        COALESCE(p.product_photos_qty, 0)                         AS product_photos_qty
    FROM raw_products p
    LEFT JOIN raw_category_translation ct
        ON LOWER(TRIM(p.product_category_name)) = LOWER(TRIM(ct.product_category_name))
    WHERE p.product_id IS NOT NULL
    ORDER BY p.product_id
)

INSERT INTO dim_products (
    product_id, category_name, category_name_english,
    product_weight_g, product_length_cm, product_height_cm,
    product_width_cm, product_photos_qty
)
SELECT
    product_id, category_name, category_name_english,
    product_weight_g, product_length_cm, product_height_cm,
    product_width_cm, product_photos_qty
FROM cleaned_products
ON CONFLICT (product_id) DO NOTHING;
