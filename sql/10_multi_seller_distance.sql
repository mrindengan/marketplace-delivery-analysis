-- Grain: one row per (multi-seller delivered order, seller).
-- Expected: 1,275 multi-seller orders in multi, before the near_pct filter (D-15).
-- Population and joins AI-drafted from D-15 (scaffold); formula from sql/09.
-- Reads core.v_delivered (M-66; edited by Claude Code, checked against the old file)
CREATE OR REPLACE VIEW core.multi_seller_km AS
WITH os AS (                                   -- one row per order and seller
    SELECT  o.order_id, oc.customer_id, i.seller_id,
            COUNT(*) OVER (PARTITION BY o.order_id) AS n_sellers   -- sellers in this order
    FROM    core.v_delivered AS o
    JOIN    core.orders AS oc ON oc.order_id = o.order_id
    JOIN    (SELECT DISTINCT order_id, seller_id FROM core.order_items) AS i
            ON i.order_id = o.order_id
),
multi AS (SELECT * FROM os WHERE n_sellers > 1)     -- expected: 1,275 orders
SELECT  m.order_id, m.seller_id,
        2 * 6371 * ASIN(SQRT(
            SIN(RADIANS(pc.med_lat - pa.med_lat) / 2) ^ 2
          + COS(RADIANS(pa.med_lat)) * COS(RADIANS(pc.med_lat))
          * SIN(RADIANS(pc.med_long - pa.med_long) / 2) ^ 2
        )) AS km
FROM    multi AS m
JOIN    core.customers AS c ON c.customer_id = m.customer_id
JOIN    core.sellers AS s ON s.seller_id = m.seller_id
JOIN    core.geo_agree AS ga ON ga.geolocation_zip_code_prefix = s.seller_zip_code_prefix
JOIN    core.geo_agree AS gc ON gc.geolocation_zip_code_prefix = c.customer_zip_code_prefix
JOIN    core.geo_prefix_med AS pa ON pa.geolocation_zip_code_prefix = s.seller_zip_code_prefix
JOIN    core.geo_prefix_med AS pc ON pc.geolocation_zip_code_prefix = c.customer_zip_code_prefix
WHERE   ga.near_pct >= 80
  AND   gc.near_pct >= 80;

-- Grain: summary of multi-seller orders and sellers
-- Expected: orders = 1,262, median_gap about 111 km, p90_gap about 488 km, max_gap about 2,337 km (M-30).
-- Shape adapted from Claude's price-gap example, 1 Nov 2026
WITH per_order AS (
    SELECT  order_id,
            COUNT(*) AS n_sellers,
            MIN(km) AS near_km,
            MAX(km) AS far_km,
            MAX(km) - MIN(km) AS gap_km
    FROM core.multi_seller_km
    GROUP BY order_id
    HAVING COUNT(*) > 1
)
SELECT  COUNT(*) AS orders,
        PERCENTILE_CONT(0.5) WITHIN GROUP (ORDER BY gap_km) AS median_gap,
        PERCENTILE_CONT(0.9) WITHIN GROUP (ORDER BY gap_km) AS p90_gap,
        MAX(gap_km) AS max_gap
FROM per_order;