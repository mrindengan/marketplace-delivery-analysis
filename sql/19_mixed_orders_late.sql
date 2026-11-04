-- Layout was AI-drafted from D-23, D-14, D-10 and D-07
-- Grain: input = one row per order item; output = one row per group (1 category, 2+ categories).
-- Expected: 96,470 orders, 6,534 late.
WITH d AS (
    SELECT  i.order_id,
            COALESCE(t.product_category_name_english, 'Uncategorised') AS cat,
            o.order_delivered_customer_date::date > o.order_estimated_delivery_date::date AS is_late
    FROM core.orders AS o
    JOIN core.order_items AS i ON i.order_id = o.order_id
    JOIN core.products AS p ON p.product_id = i.product_id
    LEFT JOIN core.category_translation AS t ON t.product_category_name = p.product_category_name
    WHERE o.order_status = 'delivered'
        AND o.order_delivered_customer_date IS NOT NULL
),
k AS (
    SELECT  order_id,
            COUNT(DISTINCT cat) AS n_cats,
            BOOL_OR(is_late) AS is_late
    FROM d
    GROUP BY order_id
)
SELECT  CASE WHEN n_cats >= 2 THEN '2+' ELSE '1' END AS cats,
        COUNT(*) AS n_orders,
        COUNT(*) FILTER (WHERE is_late) AS n_late,
        ROUND(100.0 * COUNT(*) FILTER (WHERE is_late) / COUNT(*), 2) AS late_pct,
        SUM(COUNT(*)) OVER () AS total,
        SUM(COUNT(*) FILTER (WHERE is_late)) OVER () AS total_late
FROM k
GROUP BY 1
ORDER BY 1;
