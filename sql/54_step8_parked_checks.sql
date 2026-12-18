-- Grain: query 1: input = one row per seller with a delivered one-seller order (core.v_seller, its places, M-111) and
--   their delivered one-seller orders (core.v_one_seller); output = one check row.
--   Query 2: input = delivered orders per customer state (core.v_order_fact, the D-34 groups); output = one row per state
--   above the state median late rate (13 rows).
-- Expected: query 1: 615 ranked and 2,333 unranked sellers (M-51); the most late orders of an unranked seller is 9, held
--   by 1 seller (at most 29 by construction, M-50); 1 ranked seller in MA, at place 11 by late orders and 14 by late rate,
--   74 late of 388 orders (M-49). Query 2: 13 rows, every state above the median 0.0960; late_orders_removed adds up
--   to 631.68 (M-159, sql/51 query 2), shown in n_states and total_removed on every row. Fails if any differs.
-- Read-only checks for the three parked Step 8 items (open-items B and F; M-167 to M-169): the seller at place 11 (MA) and
--   the most late orders among unranked sellers; the 13 states the D-35 state lever names.

-- Query 1: the unranked maximum and the MA seller.
-- c = each seller's delivered one-seller orders and late ones (as sql/45), joined to its places in core.v_seller.
WITH c AS (
    SELECT
        o.seller_id,
        COUNT(*) AS n_orders,
        COUNT(*) FILTER (WHERE o.is_late) AS n_late
    FROM core.v_one_seller AS o
    GROUP BY o.seller_id
),

sv AS (
    SELECT
        v.seller_state,
        v.is_ranked,
        v.rank_rate,
        v.rank_late,
        c.n_orders,
        c.n_late
    FROM core.v_seller AS v
    INNER JOIN c ON v.seller_id = c.seller_id
),

-- mx = the most late orders held by one unranked seller (fewer than 30 delivered one-seller orders, D-09).
mx AS (
    SELECT MAX(n_late) AS max_late_unranked
    FROM sv
    WHERE NOT is_ranked
)

SELECT
    COUNT(*) FILTER (WHERE sv.is_ranked) AS n_ranked,
    COUNT(*) FILTER (WHERE NOT sv.is_ranked) AS n_unranked,
    MAX(mx.max_late_unranked) AS max_late_unranked,
    COUNT(*) FILTER (WHERE NOT sv.is_ranked AND sv.n_late = mx.max_late_unranked) AS n_unranked_at_max,
    COUNT(*) FILTER (WHERE sv.is_ranked AND sv.seller_state = 'MA') AS n_ranked_ma,
    MAX(sv.rank_late) FILTER (WHERE sv.is_ranked AND sv.seller_state = 'MA') AS ma_place_late_orders,
    MAX(sv.rank_rate) FILTER (WHERE sv.is_ranked AND sv.seller_state = 'MA') AS ma_place_late_rate,
    MAX(sv.n_orders) FILTER (WHERE sv.is_ranked AND sv.seller_state = 'MA') AS ma_orders,
    MAX(sv.n_late) FILTER (WHERE sv.is_ranked AND sv.seller_state = 'MA') AS ma_late
FROM sv
CROSS JOIN mx;

-- Query 2: the states above the state median, with the D-34 rule exactly as in sql/52 (states only).
-- g = one row per customer state: delivered orders and late ones.
WITH g AS (
    SELECT
        customer_state,
        COUNT(*) AS n,
        COUNT(*) FILTER (WHERE is_late) AS n_late
    FROM core.v_order_fact
    WHERE is_delivered
    GROUP BY customer_state
),

-- gr = each state's late rate, its place (lowest rate first) and the number of states.
gr AS (
    SELECT
        customer_state,
        n,
        n_late,
        n_late::numeric / n AS rate,
        ROW_NUMBER() OVER (ORDER BY n_late::numeric / n) AS rn,
        COUNT(*) OVER () AS cnt
    FROM g
),

-- gm = the median state late rate, exact (the middle row of 27).
gm AS (
    SELECT AVG(rate) AS med
    FROM gr
    WHERE rn IN ((cnt + 1) / 2, (cnt + 2) / 2)
),

-- ab = the states above the median, each with the late orders that go away if it came down to the median.
ab AS (
    SELECT
        gr.customer_state,
        gr.n,
        gr.n_late,
        gr.rate,
        gr.n_late - gm.med * gr.n AS removed
    FROM gr
    CROSS JOIN gm
    WHERE gr.rate > gm.med
)

-- One row per state above the median, most late orders removed first; n_states and total_removed are the checks
-- against M-159 (13 and 631.68), the same on every row.
SELECT
    customer_state,
    n AS n_delivered,
    n_late,
    ROUND(100 * rate, 2) AS late_rate_pct,
    ROUND(removed, 2) AS late_orders_removed,
    COUNT(*) OVER () AS n_states,
    ROUND(SUM(removed) OVER (), 2) AS total_removed
FROM ab
ORDER BY removed DESC;
