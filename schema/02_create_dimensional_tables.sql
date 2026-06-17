-- =============================================================================
-- 02_create_dimensional_tables.sql
-- Creates the star-schema dimensional model (dims + facts).
-- Run AFTER raw tables are loaded and staging queries have been executed.
-- =============================================================================

-- =============================================
-- DIMENSION TABLES
-- =============================================

DROP TABLE IF EXISTS fct_order_items CASCADE;
DROP TABLE IF EXISTS fct_orders      CASCADE;
DROP TABLE IF EXISTS fct_payments    CASCADE;
DROP TABLE IF EXISTS fct_reviews     CASCADE;
DROP TABLE IF EXISTS dim_customers   CASCADE;
DROP TABLE IF EXISTS dim_sellers     CASCADE;
DROP TABLE IF EXISTS dim_products    CASCADE;
DROP TABLE IF EXISTS dim_dates       CASCADE;


-- ----- dim_dates -----
-- A date dimension covering the range of the dataset.
-- Pre-populated via generate_series (see staging script 04).

CREATE TABLE dim_dates (
    date_sk         SERIAL       PRIMARY KEY,
    full_date       DATE         NOT NULL UNIQUE,
    year            SMALLINT     NOT NULL,
    quarter         SMALLINT     NOT NULL,
    month           SMALLINT     NOT NULL,
    month_name      VARCHAR(15)  NOT NULL,
    week_of_year    SMALLINT     NOT NULL,
    day_of_month    SMALLINT     NOT NULL,
    day_of_week     SMALLINT     NOT NULL,   -- 0=Sun … 6=Sat
    day_name        VARCHAR(15)  NOT NULL,
    is_weekend      BOOLEAN      NOT NULL
);


-- ----- dim_customers -----
CREATE TABLE dim_customers (
    customer_sk              SERIAL       PRIMARY KEY,
    customer_unique_id       VARCHAR(50)  NOT NULL UNIQUE,
    customer_city            VARCHAR(100),
    customer_state           VARCHAR(5),
    customer_zip_code_prefix VARCHAR(10)
);


-- ----- dim_sellers -----
CREATE TABLE dim_sellers (
    seller_sk              SERIAL       PRIMARY KEY,
    seller_id              VARCHAR(50)  NOT NULL UNIQUE,
    seller_city            VARCHAR(100),
    seller_state           VARCHAR(5),
    seller_zip_code_prefix VARCHAR(10)
);


-- ----- dim_products -----
CREATE TABLE dim_products (
    product_sk               SERIAL        PRIMARY KEY,
    product_id               VARCHAR(50)   NOT NULL UNIQUE,
    category_name            VARCHAR(100),
    category_name_english    VARCHAR(100),
    product_weight_g         NUMERIC,
    product_length_cm        NUMERIC,
    product_height_cm        NUMERIC,
    product_width_cm         NUMERIC,
    product_photos_qty       INT
);


-- =============================================
-- FACT TABLES
-- =============================================

-- ----- fct_orders -----
-- Grain: one row per order
CREATE TABLE fct_orders (
    order_sk              SERIAL       PRIMARY KEY,
    order_id              VARCHAR(50)  NOT NULL UNIQUE,
    customer_sk           INT          NOT NULL REFERENCES dim_customers(customer_sk),
    order_date_sk         INT          REFERENCES dim_dates(date_sk),
    approved_date_sk      INT          REFERENCES dim_dates(date_sk),
    delivered_date_sk     INT          REFERENCES dim_dates(date_sk),
    estimated_date_sk     INT          REFERENCES dim_dates(date_sk),
    order_status          VARCHAR(30)  NOT NULL,
    purchase_timestamp    TIMESTAMP,
    delivered_timestamp   TIMESTAMP,
    estimated_delivery    TIMESTAMP,
    delivery_days         INT,            -- actual days from purchase to delivery
    estimated_days        INT,            -- expected days from purchase to est. delivery
    is_late               BOOLEAN         -- delivered after estimated date?
);


-- ----- fct_order_items -----
-- Grain: one row per item line within an order
CREATE TABLE fct_order_items (
    order_item_sk     SERIAL        PRIMARY KEY,
    order_sk          INT           NOT NULL REFERENCES fct_orders(order_sk),
    product_sk        INT           NOT NULL REFERENCES dim_products(product_sk),
    seller_sk         INT           NOT NULL REFERENCES dim_sellers(seller_sk),
    order_item_id     INT           NOT NULL,
    price             NUMERIC(10,2) NOT NULL,
    freight_value     NUMERIC(10,2) NOT NULL,
    shipping_limit    TIMESTAMP
);


-- ----- fct_payments -----
-- Grain: one row per payment method/sequence within an order
CREATE TABLE fct_payments (
    payment_sk          SERIAL        PRIMARY KEY,
    order_sk            INT           NOT NULL REFERENCES fct_orders(order_sk),
    payment_sequential  INT           NOT NULL,
    payment_type        VARCHAR(30)   NOT NULL,
    payment_installments INT          NOT NULL DEFAULT 1,
    payment_value       NUMERIC(10,2) NOT NULL
);


-- ----- fct_reviews -----
-- Grain: one row per review
CREATE TABLE fct_reviews (
    review_sk              SERIAL       PRIMARY KEY,
    order_sk               INT          NOT NULL REFERENCES fct_orders(order_sk),
    review_id              VARCHAR(50)  NOT NULL,
    review_score           SMALLINT     NOT NULL CHECK (review_score BETWEEN 1 AND 5),
    review_creation_date   TIMESTAMP,
    review_answer_date     TIMESTAMP,
    response_time_hours    NUMERIC(10,2)   -- hours between creation and answer
);
