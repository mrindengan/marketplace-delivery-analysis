-- Layout was AI-drafted from M-38 (Claude's example on different data; names filled in by me).
-- Grain: input = one row per item; output = one row per group of orders.
-- Expected: total 95,195 (96,470 delivered minus 1,275 multi-seller, D-15); n_late adds to 6,521; n_same_clock, n_before_approved and n_gap_over_46 are at most n in every row. Result and reading: D-24 and M-40 (the n_gap_over_46 zeros in b, c and d are by construction, since 46 is the largest gap among them).
WITH l AS (
    SELECT  i.order_id,
            MIN(i.shipping_limit_date) AS due,
            MAX(o.order_delivered_carrier_date) AS handed_at,
            MAX(o.order_approved_at) AS approved_at,
            BOOL_OR(o.order_delivered_customer_date::date > o.order_estimated_delivery_date::date) AS is_late  -- AI-drafted from D-07 and M-38
    FROM core.order_items AS i
    JOIN core.orders AS o ON o.order_id = i.order_id
    WHERE o.order_status = 'delivered'
        AND o.order_delivered_customer_date IS NOT NULL
    GROUP BY i.order_id
    HAVING COUNT(DISTINCT i.seller_id) = 1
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