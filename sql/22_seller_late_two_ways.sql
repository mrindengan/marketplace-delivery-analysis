-- Grain: input = one row per delivered order with one seller (core.v_one_seller); output = one row per group of orders.
-- Expected: total 95,195 (96,470 delivered minus 1,275 multi-seller, D-15); n_late adds to 6,521; n_same_clock, n_before_approved and n_gap_over_46 are at most n in every row. Result and reading: D-24 and M-40 (the n_gap_over_46 zeros in b, c and d are by construction, since 46 is the largest gap among them). Run 14 Nov 2026 on core.v_one_seller: same rows as before, M-59.
-- Layout was AI-drafted from M-38 (Claude's example on different data; names filled in by me).
WITH l AS (
    SELECT  order_id,
            order_delivered_carrier_date AS handed_at,
            order_approved_at AS approved_at,
            due,
            is_late
    FROM core.v_one_seller
)
SELECT  CASE
            WHEN handed_at IS NULL THEN 'd_no_carrier_date'            -- no carrier date
            WHEN handed_at::date > due::date THEN 'c_late_both'  -- ::date cuts off the clock; a later day counts as late either way
            WHEN handed_at > due THEN 'b_late_clock_only'        -- same day, but after the deadlines hour
            ELSE 'a_on_time_both'
        END AS grp,
        COUNT(*) AS n,
        COUNT(*) FILTER (WHERE is_late) AS n_late,
        COUNT(*) FILTER (WHERE due::time = approved_at::time) AS n_same_clock,  -- AI-drafted from M-38 (this column and the next three)
        COUNT(*) FILTER (WHERE due < approved_at) AS n_before_approved,
        MAX(due::date - approved_at::date) AS max_gap,
        COUNT(*) FILTER (WHERE due::date - approved_at::date > 46) AS n_gap_over_46,
        SUM(COUNT(*)) OVER () AS total
FROM l
GROUP BY grp
ORDER BY grp;