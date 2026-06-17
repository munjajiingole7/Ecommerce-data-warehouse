-- =============================================================================
-- 01_indexes.sql
-- Index recommendations for the star schema.
--
-- INDEXING PHILOSOPHY
-- -------------------
-- In a star schema, the most common query pattern is:
--   SELECT <measures> FROM fact JOIN dim ON sk WHERE <filter> GROUP BY <dim attr>
--
-- Therefore we need indexes on:
--   1. Fact table foreign keys (the join columns)
--   2. Frequently filtered columns in dimension tables (state, status, category)
--   3. Date columns used in range scans
--   4. Natural keys used for lookups during ETL (ON CONFLICT targets)
--
-- We avoid over-indexing: each index adds write overhead and storage.
-- Only index columns that appear in WHERE, JOIN ON, or ORDER BY of frequent queries.
-- =============================================================================


-- =============================================
-- FACT TABLE INDEXES (FK columns for joins)
-- =============================================

-- fct_orders: most-joined fact table
CREATE INDEX IF NOT EXISTS idx_fct_orders_customer_sk    ON fct_orders (customer_sk);
CREATE INDEX IF NOT EXISTS idx_fct_orders_order_date_sk  ON fct_orders (order_date_sk);
CREATE INDEX IF NOT EXISTS idx_fct_orders_status         ON fct_orders (order_status);
-- Composite: status + date used together in almost every analytics query
CREATE INDEX IF NOT EXISTS idx_fct_orders_status_date    ON fct_orders (order_status, order_date_sk);

-- fct_order_items: joins on order, product, seller
CREATE INDEX IF NOT EXISTS idx_fct_oi_order_sk           ON fct_order_items (order_sk);
CREATE INDEX IF NOT EXISTS idx_fct_oi_product_sk         ON fct_order_items (product_sk);
CREATE INDEX IF NOT EXISTS idx_fct_oi_seller_sk          ON fct_order_items (seller_sk);

-- fct_payments: join on order
CREATE INDEX IF NOT EXISTS idx_fct_pay_order_sk          ON fct_payments (order_sk);
CREATE INDEX IF NOT EXISTS idx_fct_pay_type              ON fct_payments (payment_type);

-- fct_reviews: join on order
CREATE INDEX IF NOT EXISTS idx_fct_rev_order_sk          ON fct_reviews (order_sk);


-- =============================================
-- DIMENSION TABLE INDEXES (filter columns)
-- =============================================

-- dim_dates: range filtering by year/month
CREATE INDEX IF NOT EXISTS idx_dim_dates_year_month      ON dim_dates (year, month);

-- dim_customers: filtered by state in geographic analyses
CREATE INDEX IF NOT EXISTS idx_dim_cust_state            ON dim_customers (customer_state);

-- dim_sellers: filtered by state
CREATE INDEX IF NOT EXISTS idx_dim_seller_state          ON dim_sellers (seller_state);

-- dim_products: filtered by category
CREATE INDEX IF NOT EXISTS idx_dim_prod_category         ON dim_products (category_name_english);


-- =============================================
-- RAW TABLE INDEXES (for ETL performance)
-- =============================================

-- Speed up staging DISTINCT ON / JOIN operations on raw tables
CREATE INDEX IF NOT EXISTS idx_raw_orders_order_id       ON raw_orders (order_id);
CREATE INDEX IF NOT EXISTS idx_raw_orders_customer_id    ON raw_orders (customer_id);
CREATE INDEX IF NOT EXISTS idx_raw_oi_order_id           ON raw_order_items (order_id);
CREATE INDEX IF NOT EXISTS idx_raw_customers_cuid        ON raw_customers (customer_unique_id);
CREATE INDEX IF NOT EXISTS idx_raw_products_pid          ON raw_products (product_id);
CREATE INDEX IF NOT EXISTS idx_raw_sellers_sid            ON raw_sellers (seller_id);


-- =============================================
-- WHY THESE INDEXES?
-- =============================================
--
-- | Index                          | Used in                                    | Why                                              |
-- |--------------------------------|--------------------------------------------|--------------------------------------------------|
-- | idx_fct_orders_customer_sk     | Customer analytics JOINs                   | Hash join → index nested loop, ~10x faster       |
-- | idx_fct_orders_status_date     | Almost every analytics query filters status | Composite avoids two separate index scans         |
-- | idx_fct_oi_order_sk            | Every revenue/product query joins oi→orders | FK join is the hottest path in the schema          |
-- | idx_fct_oi_product_sk          | Product analysis queries                   | Avoids full scans on the largest fact table        |
-- | idx_fct_oi_seller_sk           | Seller performance queries                 | Same as above                                     |
-- | idx_dim_dates_year_month       | Monthly aggregations in revenue/delivery   | B-tree range scan instead of full table scan       |
-- | idx_dim_cust_state             | State-wise delivery, geographic analysis   | Selective filter on 27 Brazilian states            |
-- | idx_dim_prod_category          | Category performance queries               | Avoids scanning entire products dim                |
