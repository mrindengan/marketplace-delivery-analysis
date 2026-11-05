-- Grain: input = one row per seller (CTE s); output = one row per minimum.
-- Expected: more sellers ranked at 20 than at 30, more at 30 than at 50. Fails if 30 is not 615, or the order is not 20 > 30 > 50.
-- AI line: none drafted; layout from the task card (Claude's example on different data, names filled in by me)
WITH p AS (
    SELECT  o.order_id,
            MIN(i.seller_id) AS seller_id,
            BOOL_OR(o.order_delivered_customer_date::date > o.order_estimated_delivery_date::date) AS is_late
    FROM core.orders AS o
    JOIN core.order_items AS i ON i.order_id = o.order_id
    WHERE o.order_status = 'delivered'
        AND o.order_delivered_customer_date IS NOT NULL
    GROUP BY o.order_id
    HAVING COUNT(DISTINCT i.seller_id) = 1
),
s AS (
    SELECT  seller_id,
        COUNT(*) AS n_orders,
        COUNT(*) FILTER (WHERE is_late) AS n_late
    FROM p
    GROUP BY seller_id
),
m(min_n) AS (VALUES (20), (30), (50)),
r AS (
    SELECT  m.min_n,
            s.seller_id,
            s.n_orders,
            s.n_late,
            RANK() OVER (PARTITION BY m.min_n ORDER BY s.n_late::numeric / s.n_orders DESC, s.n_orders DESC) AS pos
    FROM s
    CROSS JOIN m
    WHERE s.n_orders >= m.min_n
)
SELECT  min_n,
        COUNT(*) AS n_ranked
FROM r
GROUP BY min_n
ORDER BY min_n;
