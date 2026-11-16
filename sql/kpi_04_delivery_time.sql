-- Layout AI-drafted from M-03, M-04, D-07 and D-08 (Claude's example on different data); I filled in the names.
-- Grain: input = one row per order; output = one row.
-- Expected: 96,470 orders.
-- Reads core.v_delivered (M-66; edited by Claude Code, checked against the old file)
WITH base AS (
    SELECT  order_id,
            order_purchase_timestamp::date AS purchase_day,
            order_estimated_delivery_date::date AS estimated_day,
            order_delivered_customer_date::date AS delivered_day
    FROM core.v_delivered
)
SELECT  COUNT(*) AS n_orders,
        PERCENTILE_CONT(0.5) WITHIN GROUP (ORDER BY delivered_day - purchase_day) AS k6_median_days,
        COUNT(*) FILTER (WHERE delivered_day > estimated_day) AS n_late,
        AVG(delivered_day - estimated_day) FILTER (WHERE delivered_day > estimated_day) AS k7_mean_days_late,
        PERCENTILE_CONT(0.5) WITHIN GROUP (ORDER BY delivered_day - estimated_day)
            FILTER (WHERE delivered_day > estimated_day) AS k7_median_days_late
FROM base;