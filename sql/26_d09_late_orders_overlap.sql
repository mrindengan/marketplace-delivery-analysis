-- Grain: input = one row per seller per minimum (CTE top); output = one row per other minimum (20 and 50).
-- Expected: n_in_ref is the same on both rows (the list at 30) and at least 10. Fails if the two rows differ. n_missing is read against 3 (D-09) only after that.
-- AI line: AI-drafted from D-25 and M-43: this file's layout and the joined WITH chain (p, s, m and r are copied from sql/24); top, ref and the final SELECT are my own text from 5 Nov.; Copy of sql/25 with the sort changed to late orders, then rate (my edit)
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
            RANK() OVER (PARTITION BY m.min_n ORDER BY s.n_late DESC, s.n_late::numeric / s.n_orders DESC) AS pos
    FROM s
    CROSS JOIN m
    WHERE s.n_orders >= m.min_n
),
top AS (SELECT * FROM r WHERE pos <= 10),                     -- places 1 to 10 for every minimum, ties included (M-43)
ref AS (SELECT seller_id FROM top WHERE min_n = 30)           -- the names at minimum 30 (10 or more, ties included)
SELECT  o.min_n,
        COUNT(*) AS n_in_ref,
        COUNT(*) FILTER (WHERE t.seller_id IS NULL) AS n_missing
FROM ref
CROSS JOIN (VALUES (20), (50)) AS o(min_n)
LEFT JOIN top AS t
    ON t.seller_id = ref.seller_id AND t.min_n = o.min_n
GROUP BY o.min_n
ORDER BY o.min_n;