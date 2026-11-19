-- Grain: one row per delivered one-seller order.
-- Expected: 95,195 one-seller orders before the filters; the view holds 94,496 orders (95,195 - 698 - 1; D-16, D-18), maximum km 3,398.49.
-- AI-drafted from D-15 and copied from sql/10.
-- Reads core.v_delivered (M-66; edited by Claude Code, checked against the old file)
CREATE OR REPLACE VIEW core.order_km AS
WITH os AS (                                   -- one row per order and seller
    SELECT
        o.order_id,
        oc.customer_id,
        i.seller_id,
        COUNT(*) OVER (PARTITION BY o.order_id) AS n_sellers   -- sellers in this order
    FROM core.v_delivered AS o
    JOIN core.orders AS oc ON oc.order_id = o.order_id
    JOIN (SELECT DISTINCT
        order_id,
        seller_id
    FROM core.order_items) AS i
        ON i.order_id = o.order_id
),

single AS (
    SELECT * FROM os
    WHERE n_sellers = 1
)     -- expected: 95,195 orders

SELECT
    m.order_id,
    m.seller_id,
    2 * 6371 * ASIN(SQRT(
        SIN(RADIANS(pc.med_lat - pa.med_lat) / 2) ^ 2
        + COS(RADIANS(pa.med_lat)) * COS(RADIANS(pc.med_lat))
        * SIN(RADIANS(pc.med_long - pa.med_long) / 2) ^ 2
    )) AS km
FROM single AS m
JOIN core.customers AS c ON c.customer_id = m.customer_id
JOIN core.sellers AS s ON s.seller_id = m.seller_id
JOIN core.geo_agree AS ga ON ga.geolocation_zip_code_prefix = s.seller_zip_code_prefix
JOIN core.geo_agree AS gc ON gc.geolocation_zip_code_prefix = c.customer_zip_code_prefix
JOIN core.geo_prefix_med AS pa ON pa.geolocation_zip_code_prefix = s.seller_zip_code_prefix
JOIN core.geo_prefix_med AS pc ON pc.geolocation_zip_code_prefix = c.customer_zip_code_prefix
WHERE
    ga.near_pct >= 80
    AND gc.near_pct >= 80
    AND m.order_id <> '8ad3f1d0f96992e43566c4c82c9f6c58'; -- D-18: one impossible-distance order (8,678 km) is left out by name.
