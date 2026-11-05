-- Grain: 11 separate checks on raw tables; input is one row per CSV line, output is one summary row per check (check 2: one row per table).
-- AI line: Grain comment AI-drafted from this file's own code (sweep, 5 Nov 2026); comment only, no query changed.
-- 1. Missing values: NULL (no value) vs '' (empty text)
SELECT
    COUNT(*) AS all_rows,
    COUNT(*) FILTER (WHERE order_approved_at IS NULL) AS null_rows_approved,
    COUNT(*) FILTER (WHERE order_approved_at = '') AS empty_rows_approved,
    COUNT(*) FILTER (WHERE order_delivered_carrier_date IS NULL) AS null_rows_carrier_date,
    COUNT(*) FILTER (WHERE order_delivered_carrier_date = '') AS empty_rows_carrier_date,
    COUNT(*) FILTER (WHERE order_delivered_customer_date IS NULL) AS null_rows_customer_date,
    COUNT(*) FILTER (WHERE order_delivered_customer_date = '') AS empty_rows_customer_date
FROM raw.orders;

-- 2. Key test: is order_id, customer_id, seller_id, product_id unique?
SELECT 'orders' AS tbl,
    COUNT(*) AS all_rows,
    COUNT(DISTINCT order_id) AS distinct_keys,
    COUNT(*) FILTER(WHERE order_id IS NULL OR order_id = '') AS missing_keys
FROM raw.orders
UNION ALL
SELECT 'customers',
    COUNT(*),
    COUNT(DISTINCT customer_id),
    COUNT(*) FILTER(WHERE customer_id IS NULL OR customer_id = '') AS missing_keys
FROM raw.customers
UNION ALL
SELECT 'sellers',
    COUNT(*),
    COUNT(DISTINCT seller_id),
    COUNT(*) FILTER(WHERE seller_id IS NULL OR seller_id = '') AS missing_keys
FROM raw.sellers
UNION ALL
SELECT 'products',
    COUNT(*),
    COUNT(DISTINCT product_id),
    COUNT(*) FILTER(WHERE product_id IS NULL OR product_id = '') AS missing_keys
FROM raw.products;

-- 3. Key made of two columns (order_items)
SELECT
    COUNT(*) AS all_rows,
    COUNT(DISTINCT(order_id, order_item_id)) AS distinct_pairs,
    COUNT(*) FILTER (WHERE order_id IS NULL OR order_id = '' OR order_item_id IS NULL OR order_item_id = '') AS missing_keys
FROM raw.order_items;

-- how many real people are in raw.customers?
SELECT COUNT(DISTINCT customer_unique_id) FROM raw.customers;

-- 4. Is the key of reviews unique?
SELECT
    COUNT(*)                                AS all_rows,
    COUNT(DISTINCT review_id)               AS distinct_review_ids,
    COUNT(DISTINCT (review_id, order_id))   AS distinct_pairs,
    COUNT(DISTINCT order_id)                AS distinct_orders
FROM raw.reviews;

-- 5. Missing values on reviews: NULL (no value) vs '' (empty text)
SELECT
    COUNT(*) AS all_rows,
    COUNT(*) FILTER (WHERE review_score IS NULL) AS null_rows_review_score,
    COUNT(*) FILTER (WHERE review_score = '') AS empty_rows_review_score,
    COUNT(*) FILTER (WHERE review_creation_date IS NULL) AS null_rows_review_create_date,
    COUNT(*) FILTER (WHERE review_creation_date = '') AS empty_rows_review_create_date,
    COUNT(*) FILTER (WHERE review_answer_timestamp IS NULL) AS null_rows_review_answer,
    COUNT(*) FILTER (WHERE review_answer_timestamp = '') AS empty_rows_review_answer
FROM raw.reviews;

-- 6. Missing values on products: NULL (no value) vs '' (empty text)
SELECT
    COUNT(*) AS all_rows,
    COUNT(*) FILTER (WHERE product_category_name IS NULL) AS null_rows_category,
    COUNT(*) FILTER (WHERE product_category_name = '') AS empty_rows_category,
    COUNT(*) FILTER (WHERE product_name_lenght IS NULL) AS null_rows_name_lenght,
    COUNT(*) FILTER (WHERE product_name_lenght = '') AS empty_rows_name_lenght,
    COUNT(*) FILTER (WHERE product_description_lenght IS NULL) AS null_rows_desc_lenght,
    COUNT(*) FILTER (WHERE product_description_lenght = '') AS empty_rows_desc_lenght,
    COUNT(*) FILTER (WHERE product_photos_qty IS NULL) AS null_rows_photos,
    COUNT(*) FILTER (WHERE product_photos_qty = '') AS empty_rows_photos,
    COUNT(*) FILTER (WHERE product_weight_g IS NULL) AS null_rows_weight,
    COUNT(*) FILTER (WHERE product_weight_g = '') AS empty_rows_weight,
    COUNT(*) FILTER (WHERE product_length_cm IS NULL) AS null_rows_length,
    COUNT(*) FILTER (WHERE product_length_cm = '') AS empty_rows_length,
    COUNT(*) FILTER (WHERE product_height_cm IS NULL) AS null_rows_height,
    COUNT(*) FILTER (WHERE product_height_cm = '') AS empty_rows_height,
    COUNT(*) FILTER (WHERE product_width_cm IS NULL) AS null_rows_width,
    COUNT(*) FILTER (WHERE product_width_cm = '') AS empty_rows_width
FROM raw.products;

-- 7. Is the key of category_translation unique?
SELECT
    COUNT(*) AS all_rows,
    COUNT(DISTINCT product_category_name) AS distinct_keys,
    COUNT(*) FILTER (WHERE product_category_name IS NULL OR product_category_name = '') AS missing_keys
FROM raw.category_translation;

-- 8. Is the key of payments unique?
SELECT
    COUNT(*) AS all_rows,
    COUNT(DISTINCT order_id) AS distinct_orders,
    COUNT(DISTINCT (order_id, payment_sequential)) AS distinct_pairs,
    COUNT(*) FILTER (WHERE order_id IS NULL OR order_id = '' OR payment_sequential IS NULL OR payment_sequential = '') AS missing_keys
FROM raw.payments;

-- 9. Missing values on payments: NULL vs ''
SELECT
    COUNT(*) AS all_rows,
    COUNT(*) FILTER (WHERE payment_sequential IS NULL) AS null_rows_sequential,
    COUNT(*) FILTER (WHERE payment_sequential = '') AS empty_rows_sequential,
    COUNT(*) FILTER (WHERE payment_installments IS NULL) AS null_rows_installments,
    COUNT(*) FILTER (WHERE payment_installments = '') AS empty_rows_installments,
    COUNT(*) FILTER (WHERE payment_value IS NULL) AS null_rows_value,
    COUNT(*) FILTER (WHERE payment_value = '') AS empty_rows_value
FROM raw.payments;

-- 10. Shape of geolocation: does the zip prefix repeat (so there is no key)?
SELECT 
    COUNT(*) AS all_rows,
    COUNT(DISTINCT geolocation_zip_code_prefix) AS distinct_zips,
    COUNT(*) FILTER (WHERE geolocation_zip_code_prefix IS NULL OR geolocation_zip_code_prefix = '') AS missing_zips
FROM raw.geolocation;

-- 11. Missing values on geolocation: NULL vs '' (lat and lng are the columns that get cast)
SELECT
    COUNT(*) AS all_rows,
    COUNT(*) FILTER (WHERE geolocation_lat IS NULL) AS null_rows_lat,
    COUNT(*) FILTER (WHERE geolocation_lat = '') AS empty_rows_lat,
    COUNT(*) FILTER (WHERE geolocation_lng IS NULL) AS null_rows_long,
    COUNT(*) FILTER (WHERE geolocation_lng = '') AS empty_rows_long
FROM raw.geolocation;