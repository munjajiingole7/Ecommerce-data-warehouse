-- =============================================================================
-- 02_stg_sellers.sql
-- Cleans raw_sellers → dim_sellers.
--
-- Steps:
--   1. Deduplicate on seller_id.
--   2. Standardise city/state.
--   3. Fill NULLs with defaults.
-- =============================================================================

WITH cleaned_sellers AS (
    SELECT DISTINCT ON (seller_id)
        seller_id,
        COALESCE(seller_zip_code_prefix, '00000')   AS seller_zip_code_prefix,
        COALESCE(INITCAP(TRIM(seller_city)), 'Unknown') AS seller_city,
        COALESCE(UPPER(TRIM(seller_state)), 'XX')       AS seller_state
    FROM raw_sellers
    WHERE seller_id IS NOT NULL
    ORDER BY seller_id
)

INSERT INTO dim_sellers (seller_id, seller_city, seller_state, seller_zip_code_prefix)
SELECT seller_id, seller_city, seller_state, seller_zip_code_prefix
FROM cleaned_sellers
ON CONFLICT (seller_id) DO NOTHING;
