-- =============================================================================
-- 01_stg_customers.sql
-- Cleans raw_customers and loads dim_customers.
--
-- Cleaning steps:
--   1. Deduplicate on customer_unique_id (a person can have multiple
--      customer_id entries; we keep the most recent).
--   2. Standardise city names to title case.
--   3. Handle NULLs / blanks in city and state.
-- =============================================================================

-- Staging CTE
WITH ranked_customers AS (
    SELECT
        customer_unique_id,
        customer_zip_code_prefix,
        -- Standardise city: trim whitespace, convert to title-case
        INITCAP(TRIM(customer_city))                          AS customer_city,
        UPPER(TRIM(customer_state))                           AS customer_state,
        ROW_NUMBER() OVER (
            PARTITION BY customer_unique_id
            ORDER BY customer_id DESC          -- keep latest record per unique customer
        ) AS rn
    FROM raw_customers
    WHERE customer_unique_id IS NOT NULL
),

cleaned AS (
    SELECT
        customer_unique_id,
        COALESCE(customer_city, 'Unknown')    AS customer_city,
        COALESCE(customer_state, 'XX')        AS customer_state,
        COALESCE(customer_zip_code_prefix, '00000') AS customer_zip_code_prefix
    FROM ranked_customers
    WHERE rn = 1
)

INSERT INTO dim_customers (customer_unique_id, customer_city, customer_state, customer_zip_code_prefix)
SELECT
    customer_unique_id,
    customer_city,
    customer_state,
    customer_zip_code_prefix
FROM cleaned
ON CONFLICT (customer_unique_id) DO NOTHING;
