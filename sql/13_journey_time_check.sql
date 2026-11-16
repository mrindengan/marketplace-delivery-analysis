-- Grain: input = one row per delivered order; output = one row per group.
-- Expected: total 96,470 = a 23 + b 1,350 + others 95,097; median_journey -2, 6 and 7 days; one delivered order has no carrier date, so no journey time (M-32).
-- Scaffold AI-drafted from M-31; I filled in the names.
-- Reads core.v_delivered (M-66; edited by Claude Code, checked against the old file)
WITH base AS ( -- expected: 96,470
    SELECT  o.order_id,
            o.order_delivered_customer_date,
            o.order_delivered_carrier_date,
            o.order_approved_at
    FROM core.v_delivered AS o
),
labelled AS (
    SELECT  b.*,
            CASE
                WHEN b.order_delivered_customer_date < b.order_delivered_carrier_date THEN 'a_delivered_before_carrier'
                WHEN b.order_delivered_carrier_date < b.order_approved_at THEN 'b_carrier_before_approval'
                ELSE 'others'
            END AS grp,
            b.order_delivered_customer_date::date - b.order_delivered_carrier_date::date AS journey_days
    FROM base AS b
)
SELECT  grp,
        COUNT(*) AS n_orders,
        COUNT(*) FILTER(WHERE journey_days IS NOT NULL) AS n_with_journey,
        PERCENTILE_CONT(0.5) WITHIN GROUP (ORDER BY journey_days) AS median_journey,
        SUM(COUNT(*)) OVER () AS total
FROM labelled
GROUP BY grp
ORDER BY grp;