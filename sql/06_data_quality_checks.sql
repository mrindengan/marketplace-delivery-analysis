-- 06_data_quality_checks.sql
-- Step 4 data-quality checks (P1). Read-only: every statement is a SELECT, so it is safe to re-run.
-- Grain: each query says what it counts (orders, order items or review rows).
-- Source: the queries I typed in psql on 30-31 Oct 2026, collected into this file by Claude.
--   Line breaks added for reading; no logic changed. Expected results are what psql printed then.
-- Run in psql:  \i sql/06_data_quality_checks.sql
-- Results feed docs/data_quality_log.md and D-12, D-13, D-14, M-23 to M-27 in docs/decisions.md.

-- ==== Date conflicts in core.orders (D-12) ====

-- 1a. Delivered to the customer before the carrier hand-over.
-- Expected (30 Oct): 23
SELECT COUNT(*)
FROM core.orders
WHERE order_delivered_customer_date < order_delivered_carrier_date;

-- 1b. Carrier hand-over before approval.
-- Expected: 1359
SELECT COUNT(*)
FROM core.orders
WHERE order_delivered_carrier_date < order_approved_at;

-- 1c. Approval before purchase.
-- Expected: 0
SELECT COUNT(*)
FROM core.orders
WHERE order_approved_at < order_purchase_timestamp;

-- 1d. Delivered to the customer before purchase.
-- Expected: 0
SELECT COUNT(*)
FROM core.orders
WHERE order_delivered_customer_date < order_purchase_timestamp;

-- 2a. Statuses of the 23 (check 1a).
-- Expected: delivered | 23
SELECT
    order_status,
    COUNT(*)
FROM core.orders
WHERE order_delivered_customer_date < order_delivered_carrier_date
GROUP BY order_status;

-- 2b. Size of the gap for the 23.
-- Expected: 00:23:18 | 16 days 02:18:29
SELECT
    MIN(order_delivered_carrier_date - order_delivered_customer_date),
    MAX(order_delivered_carrier_date - order_delivered_customer_date)
FROM core.orders
WHERE order_delivered_customer_date < order_delivered_carrier_date;

-- 2c. Statuses of the 1,359 (check 1b).
-- Expected: shipped | 9, delivered | 1350
SELECT
    order_status,
    COUNT(*)
FROM core.orders
WHERE order_delivered_carrier_date < order_approved_at
GROUP BY order_status;

-- 2d. Size of the gap for the 1,359.
-- Expected: 00:00:21 | 171 days 05:15:22
SELECT
    MIN(order_approved_at - order_delivered_carrier_date),
    MAX(order_approved_at - order_delivered_carrier_date)
FROM core.orders
WHERE order_delivered_carrier_date < order_approved_at;

-- 3. Either problem (the union). 23 + 1,359 = 1,382, so the two groups do not overlap.
-- Expected: 1382
SELECT COUNT(*)
FROM core.orders
WHERE
    order_delivered_customer_date < order_delivered_carrier_date
    OR order_delivered_carrier_date < order_approved_at;

-- ==== Delivered on the purchase day (M-23) ====

-- 4a. Delivered on the purchase day, within the K6 population.
-- Expected (30 Oct): 96470 | 1 | 0.00  (0.00 is rounding; the count is 1)
SELECT
    COUNT(*) AS delivered_orders,
    COUNT(*) FILTER (WHERE order_purchase_timestamp::date = order_delivered_customer_date::date) AS same_day,
    ROUND(
        100.0 * COUNT(*) FILTER (WHERE order_purchase_timestamp::date = order_delivered_customer_date::date) / COUNT(*),
        2
    ) AS pct_same_day
FROM core.orders
WHERE order_status = 'delivered' AND order_delivered_customer_date IS NOT NULL;

-- 4b. Time from purchase to delivery for that order.
-- Expected: 12:48:07 | 12:48:07
SELECT
    MIN(order_delivered_customer_date - order_purchase_timestamp),
    MAX(order_delivered_customer_date - order_purchase_timestamp)
FROM core.orders
WHERE
    order_status = 'delivered' AND order_delivered_customer_date IS NOT NULL
    AND order_purchase_timestamp::date = order_delivered_customer_date::date;

-- ==== Reviews written before delivery (D-13, M-24) ====

-- 5a. review_creation_date values with a time of day.
-- Expected (31 Oct): 85
SELECT COUNT(*) FILTER (WHERE review_creation_date::time <> '00:00:00')
FROM core.reviews;

-- 5b. Reviews written before the delivery day, and how many are on late orders (D-07).
--     Same as my first version of this query, plus the flagged_late column.
-- Expected: 96353 | 95824 | 5126 | 5100 | 4777
SELECT
    COUNT(*) AS review_rows,
    COUNT(DISTINCT r.order_id) AS orders,
    COUNT(*) FILTER (WHERE r.review_creation_date::date < o.order_delivered_customer_date::date) AS before_delivered,
    COUNT(DISTINCT r.order_id) FILTER (WHERE r.review_creation_date::date < o.order_delivered_customer_date::date)
        AS flagged_orders,
    COUNT(
        *) FILTER (
        WHERE r.review_creation_date::date < o.order_delivered_customer_date::date
        AND o.order_delivered_customer_date::date > o.order_estimated_delivery_date::date
    ) AS flagged_late
FROM core.reviews AS r
JOIN core.orders AS o ON o.order_id = r.order_id
WHERE o.order_status = 'delivered' AND o.order_delivered_customer_date IS NOT NULL;

-- 5c. Largest number of days a review came before delivery.
-- Expected: 186
SELECT MAX(o.order_delivered_customer_date::date - r.review_creation_date::date)
FROM core.reviews AS r
JOIN core.orders AS o ON o.order_id = r.order_id
WHERE
    o.order_status = 'delivered' AND o.order_delivered_customer_date IS NOT NULL
    AND r.review_creation_date::date < o.order_delivered_customer_date::date;

-- 6. Score and days late for three groups of review rows (D-13).
--    The avg_days_late column was added by Claude to my query at my request (logged in docs/ai_log.md).
-- Expected: a: late, feedback early | 4777 | 1.84 | 13.5
--           b: late, other          | 1632 | 3.53 |  1.9
--           c: on time              | 89944 | 4.29 | -13.5   (counts add up to 96353)
SELECT
    CASE WHEN
        o.order_delivered_customer_date::date > o.order_estimated_delivery_date::date
        AND r.review_creation_date::date < o.order_delivered_customer_date::date THEN 'a: late, feedback early'
    WHEN o.order_delivered_customer_date::date > o.order_estimated_delivery_date::date THEN 'b: late, other'
    ELSE 'c: on time' END AS grp,
    COUNT(*) AS n,
    ROUND(AVG(r.review_score), 2) AS avg_scores,
    ROUND(AVG(o.order_delivered_customer_date::date - o.order_estimated_delivery_date::date), 1) AS avg_days_late
FROM core.reviews AS r
JOIN core.orders AS o ON o.order_id = r.order_id
WHERE o.order_status = 'delivered' AND o.order_delivered_customer_date IS NOT NULL
GROUP BY grp
ORDER BY grp;

-- 7. Late orders with an early and a later review (M-24).
-- Expected: 4 | 2
SELECT
    COUNT(*) AS mixed_orders,
    COUNT(*) FILTER (WHERE n_scores = 1) AS mixed_same_score
FROM (
    SELECT
        r.order_id,
        COUNT(DISTINCT r.review_score) AS n_scores
    FROM core.reviews AS r
    JOIN core.orders AS o ON o.order_id = r.order_id
    WHERE
        o.order_status = 'delivered' AND o.order_delivered_customer_date IS NOT NULL
        AND o.order_delivered_customer_date::date > o.order_estimated_delivery_date::date
    GROUP BY r.order_id
    HAVING
        COUNT(*) FILTER (WHERE r.review_creation_date::date < o.order_delivered_customer_date::date) > 0
        AND COUNT(*) FILTER (WHERE r.review_creation_date::date >= o.order_delivered_customer_date::date) > 0
) AS m;

-- ==== Payments, prices, freight (M-25, M-26) ====

-- 8. Orders with no payment row (M-25).
-- Expected: 1 row: bfbd0f9bdef84302105ad712db648a6c | delivered | 2016-09-15 12:16:38 | 2016-11-09 07:47:38
SELECT
    o.order_id,
    o.order_status,
    o.order_purchase_timestamp,
    o.order_delivered_customer_date
FROM core.orders AS o
LEFT JOIN core.payments AS p ON p.order_id = o.order_id
WHERE p.order_id IS NULL;

-- 9. Zero, negative or missing price and freight (M-26).
-- Expected: 112650 | 0 | 0 | 0 | 383 | 0
SELECT
    COUNT(*) AS total_rows,
    COUNT(*) FILTER (WHERE price < 0) AS negative_price,
    COUNT(*) FILTER (WHERE price = 0) AS zero_price,
    COUNT(*) FILTER (WHERE freight_value < 0) AS negative_freight,
    COUNT(*) FILTER (WHERE freight_value = 0) AS zero_freight,
    COUNT(*) FILTER (WHERE price IS NULL OR freight_value IS NULL) AS missing
FROM core.order_items;

-- ==== shipping_limit_date (D-24, M-38 to M-40) ====

-- 10a. shipping_limit_date missing or before the purchase.
-- Expected: 112650 | 0 | 0
SELECT
    COUNT(*) AS item_rows,
    COUNT(*) FILTER (WHERE i.shipping_limit_date IS NULL) AS missing_limit,
    COUNT(*) FILTER (WHERE i.shipping_limit_date < o.order_purchase_timestamp) AS limit_before_order
FROM core.order_items AS i
JOIN core.orders AS o ON o.order_id = i.order_id;

-- 10b. Multi-item orders whose items have different limit dates (decided at Step 5 start).
-- Expected: 9803 | 336
SELECT
    COUNT(*) AS multi_item_orders,
    COUNT(*) FILTER (WHERE n_limits > 1) AS different_limits
FROM (
    SELECT
        order_id,
        COUNT(DISTINCT shipping_limit_date) AS n_limits
    FROM core.order_items
    GROUP BY order_id
    HAVING COUNT(*) > 1
) AS m;

-- ==== Shared review_id (M-27) ====

-- 11a. review_id values shared by several rows (M-27; ties to M-15).
-- Expected: 789 | 1603 | 814 | 0
SELECT
    COUNT(*) AS repeated_ids,
    SUM(n) AS rows_involved,
    SUM(n) - COUNT(*) AS extra_rows,
    COUNT(*) FILTER (WHERE n_scores > 1) AS different_scores
FROM (
    SELECT
        review_id,
        COUNT(*) AS n,
        COUNT(DISTINCT review_score) AS n_scores
    FROM core.reviews
    GROUP BY review_id
    HAVING COUNT(*) > 1
) AS d;

-- 11b. Do the shared review_ids belong to one person (customer_unique_id)?
-- Expected: 789 | 789 | 0
SELECT
    COUNT(*) AS repeated_ids,
    COUNT(*) FILTER (WHERE n_people = 1) AS same_person,
    COUNT(*) FILTER (WHERE n_people > 1) AS several_people
FROM (
    SELECT
        r.review_id,
        COUNT(DISTINCT c.customer_unique_id) AS n_people
    FROM core.reviews AS r
    JOIN core.orders AS o ON o.order_id = r.order_id
    JOIN core.customers AS c ON c.customer_id = o.customer_id
    GROUP BY r.review_id
    HAVING COUNT(*) > 1
) AS d;

-- ==== Products with no category (D-14) ====

-- 12. Sales of products with no category (D-14).
-- Expected: 112650 | 1603 | 1451 | 610
SELECT
    COUNT(*) AS item_rows,
    COUNT(*) FILTER (WHERE p.product_category_name IS NULL) AS no_category_items,
    COUNT(DISTINCT i.order_id) FILTER (WHERE p.product_category_name IS NULL) AS no_category_orders,
    COUNT(DISTINCT i.product_id) FILTER (WHERE p.product_category_name IS NULL) AS no_category_products
FROM core.order_items AS i
JOIN core.products AS p ON p.product_id = i.product_id;
