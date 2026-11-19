-- Layout was AI-drafted from D-23, M-35 and D-21
-- Grain: input = one row per order item; output = one row per category.
-- Expected: 96,470 orders, 6,534 late; total_pairs = sum of n_cats from sql/18 (at least 97,268); Uncategorised row at 1,392 orders, up to 74 rows.
-- Reads core.v_delivered (M-66; edited by Claude Code, checked against the old file)
WITH d AS (
    SELECT
        i.order_id,
        COALESCE(t.product_category_name_english, 'Uncategorised') AS cat,
        o.order_delivered_customer_date::date > o.order_estimated_delivery_date::date AS is_late
    FROM core.v_delivered AS o
    JOIN core.order_items AS i ON i.order_id = o.order_id
    JOIN core.products AS p ON p.product_id = i.product_id
    LEFT JOIN core.category_translation AS t ON t.product_category_name = p.product_category_name
),

pairs AS ( -- pairs = one row per order and category (the future Step 6 link list)
    SELECT DISTINCT
        order_id,
        cat,
        is_late
    FROM d
),

c AS ( -- c = one row per category
    SELECT
        cat,
        COUNT(*) AS n,
        COUNT(*) FILTER (WHERE is_late) AS n_late
    FROM pairs
    GROUP BY cat
)

SELECT
    cat,
    n,
    n_late,
    ROUND(100.0 * n_late / n, 2) AS late_pct,
    ROUND(100.0 * n_late / (
        SELECT COUNT(DISTINCT order_id) FROM pairs
        WHERE is_late
    ), 2) AS share_of_late,
    CASE WHEN n < 100 THEN 'small' END AS mark,
    SUM(n) OVER () AS total_pairs,
    (SELECT COUNT(DISTINCT order_id) FROM pairs) AS total_orders,
    (
        SELECT COUNT(DISTINCT order_id) FROM pairs
        WHERE is_late
    ) AS total_late
FROM c
ORDER BY n_late DESC, cat ASC;
