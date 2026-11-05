-- Grain: input = one row per seller per minimum (CTE top); output = one row per other minimum (20 and 50).
-- Expected: n_in_ref is 11 on both rows (D-25, M-43: 11 names at 30). Counting rule (D-26): read n_missing_qualify, not n_missing; n_qualify is 11 at 20 and 4 at 50, n_missing_qualify is 5 and 0. Fails if any of these differs. More than 3 missing is a fail (D-09).
-- AI line: AI-drafted from D-25 and M-43: this file's layout and the joined WITH chain (p, s, m and r are copied from sql/24); top, ref and the final SELECT are my own text from 5 Nov. The n_qualify and n_missing_qualify columns are my own edit.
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
),
top AS (SELECT * FROM r WHERE pos <= 10),                     -- places 1 to 10 for every minimum, ties included (M-43)
ref AS (SELECT seller_id, n_orders FROM top WHERE min_n = 30)           -- the names at minimum 30 (11 with the tie)
SELECT  o.min_n,
        COUNT(*) AS n_in_ref,
        COUNT(*) FILTER (WHERE t.seller_id IS NULL) AS n_missing,
        COUNT(*) FILTER (WHERE ref.n_orders >= o.min_n) AS n_qualify,
        COUNT(*) FILTER (WHERE ref.n_orders >= o.min_n
                            AND t.seller_id IS NULL) AS n_missing_qualify
FROM ref
CROSS JOIN (VALUES (20), (50)) AS o(min_n)
LEFT JOIN top AS t
    ON t.seller_id = ref.seller_id AND t.min_n = o.min_n
GROUP BY o.min_n
ORDER BY o.min_n;
