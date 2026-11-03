-- Layout AI-drafted from D-07, M-03, M-33 and D-15 (Claude's example on different data); I filled in the names.
-- Grain: input = one row per order; output = one row per band.
-- Expected: 94,496 orders.
WITH t AS (
    SELECT  k.order_id,
            k.km,
            o.order_purchase_timestamp::date AS purchase_day,
            o.order_estimated_delivery_date::date AS estimated_day,
            o.order_delivered_customer_date::date AS delivered_day
    FROM    core.order_km AS k
    JOIN    core.orders AS o ON o.order_id = k.order_id
),
b AS (
    SELECT  t.*,
            CASE
                WHEN km < 200 THEN 'b1_0-200'
                WHEN km < 450 THEN 'b2_200-450'
                WHEN km < 800 THEN 'b3_450-800'
                WHEN km < 1500 THEN 'b4_800-1500'
                ELSE 'b5_1500+'
            END AS band
    FROM t
)
SELECT  band,
        COUNT(*) AS n_orders,
        COUNT(*) FILTER (WHERE delivered_day > estimated_day) AS n_late,
        ROUND(100.0 * COUNT(*) FILTER (WHERE delivered_day > estimated_day) / COUNT(*), 2) AS late_pct,
        PERCENTILE_CONT(0.5) WITHIN GROUP (ORDER BY delivered_day - purchase_day) AS median_delivery_days,
        PERCENTILE_CONT(0.5) WITHIN GROUP (ORDER BY estimated_day - purchase_day) AS median_estimated_days,
        SUM(COUNT(*)) OVER () AS total
FROM b
GROUP BY band
ORDER BY band;
