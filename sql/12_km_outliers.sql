-- Shape adapted from Claude's examples (price lists), 2 Nov 2026.
-- Grain: the 10 longest distances, with seller and customer location.
SELECT  k.order_id,
        k.km,
        s.seller_state,
        s.seller_zip_code_prefix,
        c.customer_state,
        c.customer_zip_code_prefix
FROM core.order_km AS k
JOIN core.orders AS o ON o.order_id = k.order_id 
JOIN core.customers AS c ON c.customer_id = o.customer_id 
JOIN core.sellers AS s ON s.seller_id = k.seller_id
ORDER BY k.km DESC 
LIMIT 10;

-- Grain: one summary row of delivered one-seller orders.
SELECT  COUNT(*) AS orders,
        COUNT(*) FILTER (WHERE km > 4400) AS over_4400,
        COUNT(*) FILTER (WHERE km > 4000) AS over_4000 
FROM core.order_km;

-- Grain: one row per prefix (two suspects).
SELECT  m.geolocation_zip_code_prefix,
        m.med_lat,
        m.med_long,
        a.n_rows,
        a.near_pct
FROM core.geo_prefix_med AS m
JOIN core.geo_agree AS a ON a.geolocation_zip_code_prefix = m.geolocation_zip_code_prefix
WHERE m.geolocation_zip_code_prefix IN ('89288', '83252');

-- Grain: one row per prefix .
SELECT  m.geolocation_zip_code_prefix,
        m.med_lat,
        m.med_long,
        a.n_rows,
        a.near_pct,
        COUNT(*) OVER () AS all_prefixes
FROM    core.geo_prefix_med AS m
JOIN    core.geo_agree AS a ON a.geolocation_zip_code_prefix = m.geolocation_zip_code_prefix
WHERE   m.med_lat NOT BETWEEN -34 AND 6
        OR m.med_long NOT BETWEEN -74 AND -34
ORDER BY a.n_rows DESC;