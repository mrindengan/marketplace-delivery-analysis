-- Grain: input = one row per delivered one-seller order (core.v_one_seller); output = one row of totals, only when a total is not the recorded one (0 rows = pass).
-- Expected: 0 rows. Recorded: 95,195 one-seller orders with 6,521 late; 615 sellers with at least 30 orders, holding 79,176 orders and 5,436 late (D-09, D-25 to D-27, M-41, M-42; sql/kpi_03).
-- Fails if: a row comes back; it shows the actual totals.
-- AI-drafted from M-65 at my request (query written by Claude; I read it and ran it).
WITH one AS (
    SELECT  seller_id,
            is_late
    FROM core.v_one_seller
),
s AS (
    -- One row per seller: all delivered one-seller orders and the late ones.
    SELECT  seller_id,
            COUNT(*) AS n_orders,
            COUNT(*) FILTER (WHERE is_late) AS n_late
    FROM one
    GROUP BY seller_id
),
ranked AS (
    -- Ranked sellers only: at least 30 delivered one-seller orders (D-09, D-27).
    SELECT  seller_id,
            n_orders,
            n_late
    FROM s
    WHERE n_orders >= 30
)
SELECT  a.n_one_seller,
        a.n_one_seller_late,
        b.n_sellers_30,
        b.n_orders_30,
        b.n_late_30
FROM (
    SELECT  COUNT(*) AS n_one_seller,
            COUNT(*) FILTER (WHERE is_late) AS n_one_seller_late
    FROM one
) AS a
CROSS JOIN (
    SELECT  COUNT(*) AS n_sellers_30,
            COALESCE(SUM(n_orders), 0) AS n_orders_30,
            COALESCE(SUM(n_late), 0) AS n_late_30
    FROM ranked
) AS b
WHERE a.n_one_seller <> 95195
    OR a.n_one_seller_late <> 6521
    OR b.n_sellers_30 <> 615
    OR b.n_orders_30 <> 79176
    OR b.n_late_30 <> 5436;
