-- =============================================================================
-- 02_query_optimization.sql
-- Demonstrates slow queries, their optimized versions, and explains why.
-- Includes EXPLAIN ANALYZE guidance.
-- =============================================================================


-- =============================================
-- EXAMPLE 1: Revenue by Category — filter early, avoid unnecessary joins
-- =============================================

-- ❌ SLOW VERSION
-- Problems:
--   1. Joins ALL tables first, including reviews (not needed for revenue).
--   2. Filters order_status in WHERE after joining everything.
--   3. Selects columns we don't need (product_weight_g, seller_city).

/*
EXPLAIN ANALYZE
SELECT
    dp.category_name_english,
    dp.product_weight_g,
    ds.seller_city,
    fo.order_status,
    fr.review_score,
    SUM(oi.price + oi.freight_value) AS revenue
FROM fct_order_items oi
JOIN fct_orders fo      ON oi.order_sk = fo.order_sk
JOIN dim_products dp    ON oi.product_sk = dp.product_sk
JOIN dim_sellers ds     ON oi.seller_sk = ds.seller_sk
LEFT JOIN fct_reviews fr ON fo.order_sk = fr.order_sk
WHERE fo.order_status = 'delivered'
GROUP BY dp.category_name_english, dp.product_weight_g,
         ds.seller_city, fo.order_status, fr.review_score
ORDER BY revenue DESC;
*/

-- ✅ OPTIMIZED VERSION
-- Improvements:
--   1. Remove unnecessary joins (sellers, reviews) — only products needed.
--   2. Filter status before aggregation via a CTE on delivered orders only.
--   3. Select only required columns.
--   4. Index on fct_orders(order_status) enables index scan for the filter.

/*
EXPLAIN ANALYZE
*/
WITH delivered_orders AS (
    SELECT order_sk
    FROM fct_orders
    WHERE order_status = 'delivered'       -- filter early: uses idx_fct_orders_status
)

SELECT
    dp.category_name_english               AS category,
    SUM(oi.price + oi.freight_value)       AS revenue,
    COUNT(*)                               AS items_sold
FROM fct_order_items oi
INNER JOIN delivered_orders d  ON oi.order_sk = d.order_sk
INNER JOIN dim_products dp     ON oi.product_sk = dp.product_sk
GROUP BY dp.category_name_english
ORDER BY revenue DESC;

-- WHY IT'S BETTER:
--   • 2 joins instead of 4 → fewer hash-join operations
--   • CTE pre-filters to ~97k delivered orders before the main join
--   • No unnecessary columns → smaller intermediate result sets
--   • GROUP BY on one column instead of five → smaller hash table
--   • Expected speedup: 3–5x on this dataset size


-- =============================================
-- EXAMPLE 2: Top customers — avoid correlated subquery
-- =============================================

-- ❌ SLOW VERSION (correlated subquery for each customer)
/*
SELECT
    dc.customer_unique_id,
    (SELECT SUM(oi.price + oi.freight_value)
     FROM fct_order_items oi
     JOIN fct_orders fo ON oi.order_sk = fo.order_sk
     WHERE fo.customer_sk = dc.customer_sk
       AND fo.order_status = 'delivered'
    ) AS lifetime_value
FROM dim_customers dc
ORDER BY lifetime_value DESC NULLS LAST
LIMIT 50;
*/

-- ✅ OPTIMIZED VERSION (single aggregation with JOIN)
SELECT
    dc.customer_unique_id,
    dc.customer_city,
    dc.customer_state,
    ROUND(SUM(oi.price + oi.freight_value), 2) AS lifetime_value,
    COUNT(DISTINCT fo.order_sk)                 AS order_count
FROM dim_customers dc
INNER JOIN fct_orders fo       ON dc.customer_sk = fo.customer_sk
INNER JOIN fct_order_items oi  ON fo.order_sk = oi.order_sk
WHERE fo.order_status = 'delivered'
GROUP BY dc.customer_unique_id, dc.customer_city, dc.customer_state
ORDER BY lifetime_value DESC
LIMIT 50;

-- WHY IT'S BETTER:
--   • Correlated subquery runs once per customer row (~96k executions)
--   • Flat join-and-aggregate runs one hash join + one group-by pass
--   • Expected speedup: 50–100x


-- =============================================
-- EXAMPLE 3: Monthly delivery stats — reduce scan with covering index
-- =============================================

-- Index that "covers" the delivery query (all needed columns in the index):
-- CREATE INDEX idx_fct_orders_delivery_cover
--     ON fct_orders (order_status, order_date_sk)
--     INCLUDE (delivery_days, is_late)
--     WHERE order_status = 'delivered';
--
-- This is a partial + covering index:
--   • Partial: only indexes delivered orders (smaller index size)
--   • Covering: includes delivery_days and is_late so Postgres can answer
--     from the index alone (index-only scan) without touching the heap.

-- The query that benefits:
SELECT
    dd.year,
    dd.month,
    ROUND(AVG(fo.delivery_days), 1)                           AS avg_days,
    ROUND(
        COUNT(CASE WHEN fo.is_late THEN 1 END)::NUMERIC
        / NULLIF(COUNT(*), 0) * 100, 2
    )                                                          AS late_pct
FROM fct_orders fo
INNER JOIN dim_dates dd ON fo.order_date_sk = dd.date_sk
WHERE fo.order_status = 'delivered'
  AND fo.delivery_days IS NOT NULL
GROUP BY dd.year, dd.month
ORDER BY dd.year, dd.month;


-- =============================================
-- HOW TO READ AN EXPLAIN PLAN
-- =============================================
--
-- Run: EXPLAIN (ANALYZE, BUFFERS, FORMAT TEXT) <your query>;
--
-- Key things to look for:
--
-- 1. Seq Scan vs Index Scan
--    Seq Scan = full table scan (often slow on large tables).
--    Index Scan / Index Only Scan = uses an index (fast, targeted).
--    → If you see Seq Scan on a large table with a selective WHERE, add an index.
--
-- 2. Nested Loop vs Hash Join vs Merge Join
--    Hash Join is typically best for large-to-large joins.
--    Nested Loop is efficient when the inner side is small or indexed.
--    → If Nested Loop shows high "actual loops" with no index, add one on the join key.
--
-- 3. Rows vs Actual Rows
--    Compare "rows=X" (estimated) with "actual rows=Y".
--    Large discrepancy → stale statistics. Run ANALYZE on the table.
--
-- 4. Sort / Sort Method
--    "Sort Method: external merge Disk" = ran out of work_mem.
--    → Increase work_mem for complex analytics, or avoid sorting large sets.
--
-- 5. Buffers: shared hit vs shared read
--    hit = data was in cache (fast)
--    read = had to go to disk (slow)
--    → High read counts suggest the table/index doesn't fit in cache.
--
-- EXAMPLE:
-- EXPLAIN (ANALYZE, BUFFERS) SELECT ... FROM fct_order_items WHERE order_sk = 42;
--
-- Without index:
--   Seq Scan on fct_order_items  (cost=0.00..2145.00 rows=5 width=48)
--     (actual time=12.3..14.5 rows=3 loops=1)
--     Buffers: shared read=1145
--     Filter: (order_sk = 42)
--     Rows Removed by Filter: 112645
--
-- With index on order_sk:
--   Index Scan using idx_fct_oi_order_sk on fct_order_items  (cost=0.42..8.50 rows=5 width=48)
--     (actual time=0.03..0.04 rows=3 loops=1)
--     Buffers: shared hit=4
--     Index Cond: (order_sk = 42)
--
-- Improvement: 14.5ms → 0.04ms = ~360x faster
