-- Grain: one row per item whose order has an approval date.
-- Expected: items at most 112,650; n_same_clock and n_before at most items. Result (psql, 2026-11-04): items 112,635; n_same_clock 88,718; n_before 127; gaps -18 to 1,056 days, median 6 (D-24).
-- Layout was AI-drafted from M-38 (Claude's example on different data; names filled in by me).
WITH g AS (
    SELECT  i.shipping_limit_date::date - o.order_approved_at::date AS day_gap,
            i.shipping_limit_date::time = o.order_approved_at::time AS same_clock,
            i.shipping_limit_date < o.order_approved_at AS before_approved
    FROM core.order_items AS i
    JOIN core.orders AS o ON o.order_id = i.order_id
    WHERE o.order_approved_at IS NOT NULL
)
SELECT  COUNT(*) AS items,
        COUNT(*) FILTER (WHERE same_clock) AS n_same_clock,
        COUNT(*) FILTER (WHERE before_approved) AS n_before,
        MIN(day_gap) AS min_gap,
        PERCENTILE_CONT(0.5) WITHIN GROUP (ORDER BY day_gap) AS median_gap,
        MAX(day_gap) AS max_gap
FROM g;