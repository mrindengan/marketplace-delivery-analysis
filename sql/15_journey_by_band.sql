-- Layout AI-drafted from D-15, M-32 and M-33 (Claude's example on different data); I filled in the names.
-- Grain: input = one row per order; output = one row per band.
-- Expected: 94,496 orders.
WITH t AS (
    SELECT  k.order_id, k.km,
            o.order_delivered_customer_date::date - o.order_delivered_carrier_date::date AS journey_days
    FROM core.order_km AS k
    JOIN core.orders AS o ON o.order_id = k.order_id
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
        COUNT(*) FILTER (WHERE journey_days >= 0) AS n_valid,
        PERCENTILE_CONT(0.5) WITHIN GROUP (ORDER BY journey_days)
            FILTER (WHERE journey_days >= 0) AS median_journey_days,
        AVG(journey_days) FILTER (WHERE journey_days >= 0) AS mean_journey_days,
        SUM(COUNT(*)) OVER () AS total
FROM b
GROUP BY band
ORDER BY band;