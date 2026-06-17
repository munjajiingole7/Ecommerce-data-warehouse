-- =============================================================================
-- 01_create_raw_tables.sql
-- Creates the raw landing tables that mirror the Olist CSV files.
-- Load CSVs into these tables first, then run the staging scripts.
-- =============================================================================

DROP TABLE IF EXISTS raw_order_reviews    CASCADE;
DROP TABLE IF EXISTS raw_order_payments   CASCADE;
DROP TABLE IF EXISTS raw_order_items      CASCADE;
DROP TABLE IF EXISTS raw_orders           CASCADE;
DROP TABLE IF EXISTS raw_products         CASCADE;
DROP TABLE IF EXISTS raw_customers        CASCADE;
DROP TABLE IF EXISTS raw_sellers          CASCADE;
DROP TABLE IF EXISTS raw_geolocation      CASCADE;
DROP TABLE IF EXISTS raw_category_translation CASCADE;


-- ----- Customers -----
CREATE TABLE raw_customers (
    customer_id               VARCHAR(50),
    customer_unique_id        VARCHAR(50),
    customer_zip_code_prefix  VARCHAR(10),
    customer_city             VARCHAR(100),
    customer_state            VARCHAR(5)
);


-- ----- Sellers -----
CREATE TABLE raw_sellers (
    seller_id               VARCHAR(50),
    seller_zip_code_prefix  VARCHAR(10),
    seller_city             VARCHAR(100),
    seller_state            VARCHAR(5)
);


-- ----- Products -----
CREATE TABLE raw_products (
    product_id                  VARCHAR(50),
    product_category_name       VARCHAR(100),
    product_name_length         INT,
    product_description_length  INT,
    product_photos_qty          INT,
    product_weight_g            NUMERIC,
    product_length_cm           NUMERIC,
    product_height_cm           NUMERIC,
    product_width_cm            NUMERIC
);


-- ----- Category Translation -----
CREATE TABLE raw_category_translation (
    product_category_name          VARCHAR(100),
    product_category_name_english  VARCHAR(100)
);


-- ----- Orders -----
CREATE TABLE raw_orders (
    order_id                      VARCHAR(50),
    customer_id                   VARCHAR(50),
    order_status                  VARCHAR(30),
    order_purchase_timestamp      TIMESTAMP,
    order_approved_at             TIMESTAMP,
    order_delivered_carrier_date  TIMESTAMP,
    order_delivered_customer_date TIMESTAMP,
    order_estimated_delivery_date TIMESTAMP
);


-- ----- Order Items -----
CREATE TABLE raw_order_items (
    order_id            VARCHAR(50),
    order_item_id       INT,
    product_id          VARCHAR(50),
    seller_id           VARCHAR(50),
    shipping_limit_date TIMESTAMP,
    price               NUMERIC(10,2),
    freight_value       NUMERIC(10,2)
);


-- ----- Order Payments -----
CREATE TABLE raw_order_payments (
    order_id              VARCHAR(50),
    payment_sequential    INT,
    payment_type          VARCHAR(30),
    payment_installments  INT,
    payment_value         NUMERIC(10,2)
);


-- ----- Order Reviews -----
CREATE TABLE raw_order_reviews (
    review_id                VARCHAR(50),
    order_id                 VARCHAR(50),
    review_score             INT,
    review_comment_title     TEXT,
    review_comment_message   TEXT,
    review_creation_date     TIMESTAMP,
    review_answer_timestamp  TIMESTAMP
);


-- ----- Geolocation -----
CREATE TABLE raw_geolocation (
    geolocation_zip_code_prefix  VARCHAR(10),
    geolocation_lat              NUMERIC(12,8),
    geolocation_lng              NUMERIC(12,8),
    geolocation_city             VARCHAR(100),
    geolocation_state            VARCHAR(5)
);
