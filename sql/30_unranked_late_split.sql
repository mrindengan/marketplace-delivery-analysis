-- Grain: input = one row per delivered one-seller order (core.v_one_seller); output = one row per seller size class ('ranked' = at least 30 orders, D-09; 'unranked' = fewer).
-- Expected: ranked 615 sellers, 79,176 orders, 5,436 late = 1,117 seller late by day + 4,319 after hand-over + 0 cannot split; unranked 2,333 sellers, 16,019 orders, 1,085 late = 342 + 742 + 1; z_unexpected 0 on both rows. The two rows add to 95,195 orders and 6,521 late (M-41). Fails if a group differs, if z_unexpected is above 0, or if the ranked row differs from the kpi_03 check row.
-- Read-only check (M-47): it splits the late orders of the small sellers that kpi_03 leaves out, with the same labels as kpi_03 (D-24 day rule).
WITH g AS (
    -- One row per order with one group label.
    SELECT  seller_id,
            is_late,
            -- The first WHEN that is true wins. A missing carrier date is tested first, because a comparison with NULL is never true.
            CASE
                WHEN NOT is_late THEN 'on_time'
                WHEN order_delivered_carrier_date IS NULL THEN 'cannot_split'
                WHEN order_delivered_carrier_date::date > due::date THEN 'seller_late_day'
                WHEN order_delivered_carrier_date::date <= due::date THEN 'after_handover'
                ELSE 'z_unexpected'  -- must stay at 0
            END AS grp
    FROM core.v_one_seller
),
s AS (
    -- One row per seller: all counts in one pass (FILTER).
    SELECT  seller_id,
            COUNT(*) AS n_orders,
            COUNT(*) FILTER (WHERE is_late) AS n_late,
            COUNT(*) FILTER (WHERE grp = 'seller_late_day') AS seller_late_day,
            COUNT(*) FILTER (WHERE grp = 'after_handover') AS after_handover,
            COUNT(*) FILTER (WHERE grp = 'cannot_split') AS cannot_split,
            COUNT(*) FILTER (WHERE grp = 'z_unexpected') AS z_unexpected
    FROM g
    GROUP BY seller_id
),
t AS (
    -- Label each seller once: ranked (at least 30 delivered one-seller orders, D-09) or unranked.
    SELECT  *,
            CASE WHEN n_orders >= 30 THEN 'ranked' ELSE 'unranked' END AS size_class
    FROM s
)
-- Add the sellers up by size class.
SELECT  size_class,
        COUNT(*) AS n_sellers,
        SUM(n_orders) AS n_orders,
        SUM(n_late) AS n_late,
        SUM(seller_late_day) AS seller_late_day,
        SUM(after_handover) AS after_handover,
        SUM(cannot_split) AS cannot_split,
        SUM(z_unexpected) AS z_unexpected
FROM t
GROUP BY size_class
ORDER BY size_class;