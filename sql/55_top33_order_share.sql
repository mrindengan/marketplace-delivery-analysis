-- Grain: input = one row per delivered one-seller order (core.v_one_seller) and one row per delivered order
--   (core.v_delivered); output = one row.
-- Expected: n_ranked 615, ranked_orders 79,176 and ranked_late 5,436 (sql/kpi_03 check row); n_top 33, top_late 2,047
--   and late_share_pct 31.33 (M-51, sql/51); n_delivered 96,470 and n_late 6,534 (sql/kpi_01). top_orders is more than
--   24,382: 2,047 - 692.4 late orders are left when no top seller is above the 1/18 median (sql/51, M-155, M-157).
--   Fails if any differs. New (first run 2026-12-19): top_orders 24,734, order_share_pct 25.64,
--   top_rate_pct 8.28 (M-170).
-- Read-only check for the Step 8 memo: how many of all delivered orders do the top 33 sellers (D-31) ship, beside their
--   31.33% of the late orders? Context for headline number 2 of D-35; it changes no lever size.

-- s = one row per ranked seller (at least 30 delivered one-seller orders, D-09): orders and late orders.
WITH s AS (
    SELECT
        seller_id,
        COUNT(*) AS n_orders,
        COUNT(*) FILTER (WHERE is_late) AS n_late
    FROM core.v_one_seller
    GROUP BY seller_id
    HAVING COUNT(*) >= 30
),

-- t = the ranked sellers in one row; the top 33 are those with more than 29 late orders (D-31, M-50).
t AS (
    SELECT
        COUNT(*) AS n_ranked,
        SUM(n_orders) AS ranked_orders,
        SUM(n_late) AS ranked_late,
        COUNT(*) FILTER (WHERE n_late > 29) AS n_top,
        SUM(n_orders) FILTER (WHERE n_late > 29) AS top_orders,
        SUM(n_late) FILTER (WHERE n_late > 29) AS top_late
    FROM s
),

-- a = all delivered orders and all late ones: the two denominators (K2, D-08).
a AS (
    SELECT
        COUNT(*) AS n_delivered,
        COUNT(*) FILTER (WHERE is_late) AS n_late
    FROM core.v_delivered
)

-- t and a have one row each, so the CROSS JOIN only puts the totals side by side.
SELECT
    t.n_ranked,
    t.ranked_orders,
    t.ranked_late,
    t.n_top,
    t.top_orders,
    t.top_late,
    a.n_delivered,
    a.n_late,
    ROUND(100.0 * t.top_orders / a.n_delivered, 2) AS order_share_pct,
    ROUND(100.0 * t.top_late / a.n_late, 2) AS late_share_pct,
    ROUND(100.0 * t.top_late / t.top_orders, 2) AS top_rate_pct
FROM t
CROSS JOIN a;
