-- Layout AI-drafted from D-15 (Claude's example on different data); I filled in the names.
-- Grain: input = one row per delivered one-seller order; output = one row.
-- Expected: 94,496 orders.
WITH p AS (
    SELECT  order_id, km
    FROM    core.order_km
)
SELECT  COUNT(*) AS n_orders,
        MIN(km) AS min_km,
        PERCENTILE_CONT(0.25) WITHIN GROUP (ORDER BY km) AS p25_km,
        PERCENTILE_CONT(0.5) WITHIN GROUP (ORDER BY km) AS p50_km,
        PERCENTILE_CONT(0.75) WITHIN GROUP (ORDER BY km) AS p75_km,
        PERCENTILE_CONT(0.9) WITHIN GROUP (ORDER BY km) AS p90_km,
        MAX(km) AS max_km
FROM p;