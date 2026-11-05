-- Grain: input = one row per seller per minimum (CTE top); output = one row per other minimum (40 and 70).
-- Expected: n_in_ref is the same on both rows (the list at 50, 10 or more, ties included). Fails if the two rows differ. Counting rule (D-26): read n_missing_qualify against 3 (D-09), only after that.
-- AI line: AI-drafted from D-26: a copy of sql/25 with the minimums 40, 50 and 70 and the reference list at 50; the counting columns are my own edit from sql/25.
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
m(min_n) AS (VALUES (40), (50), (70)),
r AS (
    SELECT  m.min_n,
            s.seller_id,
            s.n_orders,
            s.n_late,
            RANK() OVER (PARTITION BY m.min_n ORDER BY s.n_late::numeric / s.n_orders DESC, s.n_orders DESC) AS pos
    FROM s
    CROSS JOIN m
    WHERE s.n_orders >= m.min_n
),
top AS (SELECT * FROM r WHERE pos <= 10),                     -- places 1 to 10 for every minimum, ties included (M-43)
ref AS (SELECT seller_id, n_orders FROM top WHERE min_n = 50)           -- the names at minimum 50 (ties included)
SELECT  o.min_n,
        COUNT(*) AS n_in_ref,
        COUNT(*) FILTER (WHERE t.seller_id IS NULL) AS n_missing,
        COUNT(*) FILTER (WHERE ref.n_orders >= o.min_n) AS n_qualify,
        COUNT(*) FILTER (WHERE ref.n_orders >= o.min_n
                            AND t.seller_id IS NULL) AS n_missing_qualify
FROM ref
CROSS JOIN (VALUES (40), (70)) AS o(min_n)
LEFT JOIN top AS t
    ON t.seller_id = ref.seller_id AND t.min_n = o.min_n
GROUP BY o.min_n
ORDER BY o.min_n;
