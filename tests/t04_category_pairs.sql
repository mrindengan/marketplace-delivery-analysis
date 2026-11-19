-- Grain: input = one row per delivered order item with its category (population as in sql/20); output = one row of four totals, only when a total is not the recorded one (0 rows = pass).
-- Expected: 0 rows. Recorded: 97,268 order-category pairs, 6,551 late pairs, 96,470 distinct orders and 6,534 distinct late orders (D-23, M-56; sql/20).
-- Fails if: a row comes back; it shows the four actual totals.
-- AI-drafted from M-65 at my request (query written by Claude; I read it and ran it).
WITH d AS (
    SELECT
        i.order_id,
        COALESCE(t.product_category_name_english, 'Uncategorised') AS cat,
        o.order_delivered_customer_date::date > o.order_estimated_delivery_date::date AS is_late
    FROM core.orders AS o
    JOIN core.order_items AS i ON i.order_id = o.order_id
    JOIN core.products AS p ON p.product_id = i.product_id
    LEFT JOIN core.category_translation AS t ON t.product_category_name = p.product_category_name
    WHERE
        o.order_status = 'delivered'
        AND o.order_delivered_customer_date IS NOT NULL
),

pairs AS (
    -- One row per order and category.
    SELECT DISTINCT
        order_id,
        cat,
        is_late
    FROM d
),

totals AS (
    SELECT
        COUNT(*) AS n_pairs,
        COUNT(*) FILTER (WHERE is_late) AS n_late_pairs,
        COUNT(DISTINCT order_id) AS n_orders,
        COUNT(DISTINCT order_id) FILTER (WHERE is_late) AS n_late_orders
    FROM pairs
)

SELECT *
FROM totals
WHERE
    n_pairs <> 97268
    OR n_late_pairs <> 6551
    OR n_orders <> 96470
    OR n_late_orders <> 6534;
