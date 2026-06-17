-- =============================================================================
-- 08_stg_reviews.sql
-- Cleans raw_order_reviews → fct_reviews.
--
-- Steps:
--   1. Filter out reviews with invalid scores (outside 1-5).
--   2. Deduplicate: keep one review per order (highest review_id).
--   3. Calculate response_time_hours.
-- =============================================================================

WITH deduped_reviews AS (
    SELECT DISTINCT ON (order_id)
        review_id,
        order_id,
        review_score,
        review_creation_date,
        review_answer_timestamp,
        CASE
            WHEN review_answer_timestamp IS NOT NULL
                 AND review_creation_date IS NOT NULL THEN
                ROUND(
                    EXTRACT(EPOCH FROM review_answer_timestamp - review_creation_date) / 3600.0,
                    2
                )
        END AS response_time_hours
    FROM raw_order_reviews
    WHERE review_score BETWEEN 1 AND 5
      AND order_id IS NOT NULL
    ORDER BY order_id, review_id DESC
)

INSERT INTO fct_reviews (
    order_sk, review_id, review_score,
    review_creation_date, review_answer_date, response_time_hours
)
SELECT
    fo.order_sk,
    dr.review_id,
    dr.review_score,
    dr.review_creation_date,
    dr.review_answer_timestamp,
    dr.response_time_hours
FROM deduped_reviews dr
INNER JOIN fct_orders fo ON dr.order_id = fo.order_id;
