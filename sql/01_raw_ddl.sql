-- Grain: no rows; creates 9 empty raw tables, one per CSV, every column text.
-- AI line: Grain comment AI-drafted from this file's own code (sweep, 5 Nov 2026); comment only, no query changed.
-- Raw layer: every column is text, no keys yet.
CREATE SCHEMA IF NOT EXISTS raw;

DROP TABLE IF EXISTS raw.orders;
CREATE TABLE raw.orders (
    order_id text,
    customer_id text,
    order_status text,
    order_purchase_timestamp text,
    order_approved_at text,
    order_delivered_carrier_date text,
    order_delivered_customer_date text,
    order_estimated_delivery_date text
);

DROP TABLE IF EXISTS raw.order_items;
CREATE TABLE raw.order_items (
    order_id text,
    order_item_id text,
    product_id text,
    seller_id text,
    shipping_limit_date text,
    price text,
    freight_value text
);

DROP TABLE IF EXISTS raw.customers;
CREATE TABLE raw.customers (
    customer_id text,
    customer_unique_id text,
    customer_zip_code_prefix text,
    customer_city text,
    customer_state text
);

DROP TABLE IF EXISTS raw.sellers;
CREATE TABLE raw.sellers (
    seller_id text,
    seller_zip_code_prefix text,
    seller_city text,
    seller_state text
);

DROP TABLE IF EXISTS raw.reviews;
CREATE TABLE raw.reviews (
    review_id text,
    order_id text,
    review_score text,
    review_comment_title text,
    review_comment_message text,
    review_creation_date text,
    review_answer_timestamp text
);

DROP TABLE IF EXISTS raw.products;
CREATE TABLE raw.products (
    product_id text,
    product_category_name text,
    product_name_lenght text,
    product_description_lenght text,
    product_photos_qty text,
    product_weight_g text,
    product_length_cm text,
    product_height_cm text,
    product_width_cm text
);

DROP TABLE IF EXISTS raw.category_translation;
CREATE TABLE raw.category_translation (
    product_category_name text,
    product_category_name_english text
);

DROP TABLE IF EXISTS raw.payments;
CREATE TABLE raw.payments (
    order_id text,
    payment_sequential text,
    payment_type text,
    payment_installments text,
    payment_value text
);

DROP TABLE IF EXISTS raw.geolocation;
CREATE TABLE raw.geolocation (
    geolocation_zip_code_prefix text,
    geolocation_lat text,
    geolocation_lng text,
    geolocation_city text,
    geolocation_state text
);
