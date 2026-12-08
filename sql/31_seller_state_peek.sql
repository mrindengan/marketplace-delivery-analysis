-- Grain: input = one row per delivered one-seller order (core.v_one_seller); output = one row per seller state (core.sellers.seller_state), then one check row.
-- Expected: table = at most 23 rows (23 distinct seller states, D-15) and no z_unknown row; check row = 95,195 orders, 6,521 late, 0 without a state (M-41). Fails if the check row differs, if a z_unknown row appears, or if there are more than 23 rows.
-- Read-only peek for open item (ii) of 6 Nov: it shows whether a by-seller-state table would add anything. The share columns are for reading, not a check. Settled: M-49.
WITH j AS (
    -- One row per order with the state of its seller. The LEFT JOIN keeps every order; a missing state lands in z_unknown, which must stay at 0.
    SELECT
        o.is_late,
        COALESCE(s.seller_state, 'z_unknown') AS seller_state
    FROM core.v_one_seller AS o
    LEFT JOIN core.sellers AS s ON s.seller_id = o.seller_id
),

c AS (
    -- One row per seller state.
    SELECT
        seller_state,
        COUNT(*) AS n_orders,
        COUNT(*) FILTER (WHERE is_late) AS n_late
    FROM j
    GROUP BY seller_state
)

-- Late rate per state, and each state's share of all orders and of all late orders (OVER () spans all rows).
SELECT
    seller_state,
    n_orders,
    n_late,
    ROUND(100.0 * n_late / n_orders, 2) AS late_pct,
    ROUND(100.0 * n_orders / SUM(n_orders) OVER (), 2) AS share_orders_pct,
    ROUND(100.0 * n_late / SUM(n_late) OVER (), 2) AS share_late_pct
FROM c
ORDER BY n_late DESC, seller_state ASC;

-- Check: the join must neither drop nor multiply orders.
SELECT
    COUNT(*) AS n_orders,
    COUNT(*) FILTER (WHERE o.is_late) AS n_late,
    COUNT(*) FILTER (WHERE s.seller_state IS NULL) AS no_seller_state
FROM core.v_one_seller AS o
LEFT JOIN core.sellers AS s ON s.seller_id = o.seller_id;
