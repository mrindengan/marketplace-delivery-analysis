-- Layout was AI-drafted from D-14, D-10 and D-08
-- Grain: input = one row per order item; output = one row per "number of categories" group.
-- Expected: 96,470 delivered orders.
-- Expected n_with_unc: at most 1,451 (D-14, all statuses)
WITH d AS (
    SELECT  i.order_id,
            COALESCE(t.product_category_name_english, 'Uncategorised') AS cat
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
            BOOL_OR(cat = 'Uncategorised') AS has_unc
    FROM d
    GROUP BY order_id
)
SELECT  CASE WHEN n_cats >= 3 THEN '3+' ELSE n_cats::text END AS cats,
        COUNT(*) AS n_orders,
        COUNT(*) FILTER (WHERE has_unc) AS n_with_unc,
        SUM(COUNT(*)) OVER () AS total
FROM k
GROUP BY 1
ORDER BY 1;