-- Grain: v_delivered = one row per delivered order with a delivered date; v_one_seller = one row per delivered order with exactly one seller. The checks return counts.
-- Expected: v_delivered 96,470 rows and 6,534 late; v_one_seller 95,195 rows and 6,521 late; every EXCEPT count is 0 (M-41). Any other number is a fail.

-- v_delivered: the one place that says what a delivered order is (status delivered, delivered date present, late by day as in D-07).
CREATE OR REPLACE VIEW core.v_delivered AS
SELECT
    o.order_id,
    o.order_purchase_timestamp,
    o.order_approved_at,
    o.order_delivered_carrier_date,
    o.order_estimated_delivery_date,
    o.order_delivered_customer_date,
    o.order_delivered_customer_date::date > o.order_estimated_delivery_date::date AS is_late
FROM core.orders AS o
WHERE
    o.order_status = 'delivered'
    AND o.order_delivered_customer_date IS NOT NULL;

-- v_one_seller: built on v_delivered, so the delivered rule is not copied; keeps orders whose items all come from one seller (D-06).
CREATE OR REPLACE VIEW core.v_one_seller AS
SELECT
    d.order_id,
    d.order_approved_at,
    d.order_delivered_carrier_date,
    MIN(i.seller_id) AS seller_id,
    MIN(i.shipping_limit_date) AS due,
    d.is_late
FROM core.v_delivered AS d
JOIN core.order_items AS i ON i.order_id = d.order_id
GROUP BY d.order_id, d.is_late, d.order_approved_at, d.order_delivered_carrier_date
HAVING COUNT(DISTINCT i.seller_id) = 1;

-- Check 1: the size of each view. Fails on any number other than the Expected line.
SELECT
    'v_delivered' AS view_name,
    COUNT(*) AS n,
    COUNT(*) FILTER (WHERE is_late) AS n_late
FROM core.v_delivered
UNION ALL
SELECT
    'v_one_seller',
    COUNT(*),
    COUNT(*) FILTER (WHERE is_late)
FROM core.v_one_seller;

-- Check 2: v_delivered against the old base of sql/kpi_01, both ways. Columns match by position. Fails on any count above 0.
WITH old_def AS (
    SELECT
        order_id,
        order_delivered_customer_date::date > order_estimated_delivery_date::date AS is_late
    FROM core.orders
    WHERE
        order_status = 'delivered'
        AND order_delivered_customer_date IS NOT NULL
),

new_def AS (
    SELECT
        order_id,
        is_late
    FROM core.v_delivered
)

SELECT
    'in_view_not_old' AS direction,
    COUNT(*) AS n_rows
FROM (
    SELECT * FROM new_def
    EXCEPT
    SELECT * FROM old_def
) AS a
UNION ALL
SELECT
    'in_old_not_view',
    COUNT(*)
FROM (
    SELECT * FROM old_def
    EXCEPT
    SELECT * FROM new_def
) AS b;

-- Check 3: v_one_seller against the old p of sql/kpi_03 plus the sql/22 columns, both ways. EXCEPT treats two NULLs as equal, so the one order with no carrier date is compared correctly. Fails on any count above 0.
WITH old_def AS (
    SELECT
        o.order_id,
        MIN(i.seller_id) AS seller_id,
        BOOL_OR(o.order_delivered_customer_date::date > o.order_estimated_delivery_date::date) AS is_late,
        MIN(i.shipping_limit_date) AS due,
        MAX(o.order_delivered_carrier_date) AS handed_at,
        MAX(o.order_approved_at) AS approved_at
    FROM core.orders AS o
    JOIN core.order_items AS i ON i.order_id = o.order_id
    WHERE
        o.order_status = 'delivered'
        AND o.order_delivered_customer_date IS NOT NULL
    GROUP BY o.order_id
    HAVING COUNT(DISTINCT i.seller_id) = 1
),

new_def AS (
    SELECT
        order_id,
        seller_id,
        is_late,
        due,
        order_delivered_carrier_date,
        order_approved_at
    FROM core.v_one_seller
)

SELECT
    'in_view_not_old' AS direction,
    COUNT(*) AS n_rows
FROM (
    SELECT * FROM new_def
    EXCEPT
    SELECT * FROM old_def
) AS a
UNION ALL
SELECT
    'in_old_not_view',
    COUNT(*)
FROM (
    SELECT * FROM old_def
    EXCEPT
    SELECT * FROM new_def
) AS b;
