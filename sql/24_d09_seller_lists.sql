-- Grain: input = one row per seller (CTE s); output = one row per minimum.
-- Expected: more sellers ranked at 20 than at 30, more at 30 than at 50. Fails if 30 is not 615, or the order is not 20 > 30 > 50.
-- Result: D-26 update and D-27 (the minimum stays at 30).
WITH s AS (
    SELECT
        seller_id,
        COUNT(*) AS n_orders,
        COUNT(*) FILTER (WHERE is_late) AS n_late
    FROM core.v_one_seller
    GROUP BY seller_id
),

m (min_n) AS (VALUES (20), (30), (50)),

r AS (
    SELECT
        m.min_n,
        s.seller_id,
        s.n_orders,
        s.n_late,
        RANK() OVER (PARTITION BY m.min_n ORDER BY s.n_late::numeric / s.n_orders DESC, s.n_orders DESC) AS pos
    FROM s
    CROSS JOIN m
    WHERE s.n_orders >= m.min_n
)

SELECT
    min_n,
    COUNT(*) AS n_ranked
FROM r
GROUP BY min_n
ORDER BY min_n;
