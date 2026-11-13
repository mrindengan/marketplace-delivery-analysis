-- Grain: one row per delivered order.
-- Expected: total 96,470 = one_seller 95,195 + multi_seller 1,275; no_items 0 (D-15, M-57).
WITH per_order AS (
    SELECT  o.order_id,
            COUNT(DISTINCT i.seller_id) AS n_sellers
    FROM core.orders AS o
    LEFT JOIN core.order_items AS i ON i.order_id = o.order_id
    WHERE o.order_status = 'delivered' AND o.order_delivered_customer_date IS NOT NULL
    GROUP BY o.order_id
)
SELECT  COUNT(*) AS total,
        COUNT(*) FILTER (WHERE n_sellers = 1) AS one_seller,
        COUNT(*) FILTER (WHERE n_sellers > 1) AS multi_seller,
        COUNT(*) FILTER (WHERE n_sellers = 0) AS no_items
FROM per_order;

-- Grain: one row per delivered one-seller order.
-- Expected: orders = 95,195 (D-15).
WITH one_seller AS (
    SELECT  o.order_id,
            o.customer_id,
            MIN(i.seller_id) AS seller_id
    FROM core.orders AS o
    JOIN core.order_items AS i ON i.order_id = o.order_id
    WHERE o.order_status = 'delivered' AND o.order_delivered_customer_date IS NOT NULL
    GROUP BY o.order_id, o.customer_id
    HAVING COUNT(DISTINCT i.seller_id) = 1
)
SELECT  COUNT(*) AS orders,
        COUNT(*) FILTER (WHERE ga.geolocation_zip_code_prefix IS NULL) AS seller_no_point,
        COUNT(*) FILTER (WHERE gc.geolocation_zip_code_prefix IS NULL) AS customer_no_point,
        COUNT(*) FILTER (WHERE GREATEST(ga.lat_spread, ga.long_spread) > 1) AS seller_wide,
        COUNT(*) FILTER (WHERE GREATEST(gc.lat_spread, gc.long_spread) > 1) AS customer_wide,
        COUNT(*) FILTER (WHERE GREATEST(ga.lat_spread, ga.long_spread) > 1
                    OR GREATEST(gc.lat_spread, gc.long_spread) > 1) AS either_wide
FROM one_seller AS os
JOIN core.sellers AS s ON s.seller_id = os.seller_id
JOIN core.customers AS c ON c.customer_id = os.customer_id
LEFT JOIN core.geo_prefix AS ga ON ga.geolocation_zip_code_prefix = s.seller_zip_code_prefix
LEFT JOIN core.geo_prefix AS gc ON gc.geolocation_zip_code_prefix = c.customer_zip_code_prefix;

-- Grain: one row per delivered one-seller order.
-- Expected: orders = 95,195 (D-15).
WITH one_seller AS (
    SELECT  o.order_id,
            o.customer_id,
            MIN(i.seller_id) AS seller_id
    FROM core.orders AS o
    JOIN core.order_items AS i ON i.order_id = o.order_id
    WHERE o.order_status = 'delivered' AND o.order_delivered_customer_date IS NOT NULL
    GROUP BY o.order_id, o.customer_id
    HAVING COUNT(DISTINCT i.seller_id) = 1
)
SELECT  COUNT(*) AS orders,
        COUNT(*) FILTER (WHERE ga.geolocation_zip_code_prefix IS NULL) AS seller_no_point,
        COUNT(*) FILTER (WHERE gc.geolocation_zip_code_prefix IS NULL) AS customer_no_point,
        COUNT(*) FILTER (WHERE ga.near_pct < 80) AS seller_weak,
        COUNT(*) FILTER (WHERE gc.near_pct < 80) AS customer_weak,
        COUNT(*) FILTER (WHERE ga.near_pct < 80 OR gc.near_pct < 80) AS either_weak
FROM one_seller AS os
JOIN core.sellers AS s ON s.seller_id = os.seller_id
JOIN core.customers AS c ON c.customer_id = os.customer_id
LEFT JOIN core.geo_agree  AS ga ON ga.geolocation_zip_code_prefix = s.seller_zip_code_prefix
LEFT JOIN core.geo_agree  AS gc ON gc.geolocation_zip_code_prefix = c.customer_zip_code_prefix;

-- Grain: one row per delivered one-seller order.
-- Expected: orders = 95,195 (D-15).
WITH one_seller AS (
    SELECT  o.order_id,
            o.customer_id,
            MIN(i.seller_id) AS seller_id
    FROM core.orders AS o
    JOIN core.order_items AS i ON i.order_id = o.order_id
    WHERE o.order_status = 'delivered' AND o.order_delivered_customer_date IS NOT NULL
    GROUP BY o.order_id, o.customer_id
    HAVING COUNT(DISTINCT i.seller_id) = 1
)
SELECT  COUNT(*) AS orders,
        COUNT(*) FILTER (WHERE ga.geolocation_zip_code_prefix IS NULL) AS seller_no_point,
        COUNT(*) FILTER (WHERE gc.geolocation_zip_code_prefix IS NULL) AS customer_no_point,
        COUNT(*) FILTER (WHERE ga.pct_20 < 80 OR gc.pct_20 < 80) AS r20_c80,
        COUNT(*) FILTER (WHERE ga.pct_20 < 60 OR gc.pct_20 < 60) AS r20_c60,
        COUNT(*) FILTER (WHERE ga.near_pct < 80 OR gc.near_pct <80) AS r50_c80,
        COUNT(*) FILTER (WHERE ga.near_pct < 60 OR gc.near_pct < 60) AS r50_c60,
        COUNT(*) FILTER (WHERE ga.pct_100 < 80 OR gc.pct_100 < 80) AS r100_c80,
        COUNT(*) FILTER (WHERE ga.pct_100 < 60 OR gc.pct_100 < 60) AS r100_c60
FROM one_seller AS os
JOIN core.sellers AS s ON s.seller_id = os.seller_id
JOIN core.customers AS c ON c.customer_id = os.customer_id
LEFT JOIN core.geo_agree  AS ga ON ga.geolocation_zip_code_prefix = s.seller_zip_code_prefix
LEFT JOIN core.geo_agree  AS gc ON gc.geolocation_zip_code_prefix = c.customer_zip_code_prefix;

-- Grain: one row per customer_state.
-- Expected: orders add to 95,195 and all_left_out = 698 (D-16).
WITH one_seller AS (
  SELECT  o.order_id, o.customer_id, MIN(l.seller_id) AS seller_id
  FROM    core.orders AS o
  JOIN    core.order_items AS l ON l.order_id = o.order_id
  WHERE   o.order_status = 'delivered' AND o.order_delivered_customer_date IS NOT NULL
  GROUP BY o.order_id, o.customer_id
  HAVING  COUNT(DISTINCT l.seller_id) = 1
),
flagged AS (                                    -- the flag, defined once
  SELECT  c.customer_state,
          (ga.geolocation_zip_code_prefix IS NULL OR gc.geolocation_zip_code_prefix IS NULL
           OR ga.near_pct < 80 OR gc.near_pct < 80) AS left_out
  FROM    one_seller ob
  JOIN    core.sellers b ON b.seller_id = ob.seller_id
  JOIN    core.customers  c ON c.customer_id = ob.customer_id
  LEFT JOIN core.geo_agree ga ON ga.geolocation_zip_code_prefix = b.seller_zip_code_prefix
  LEFT JOIN core.geo_agree gc ON gc.geolocation_zip_code_prefix = c.customer_zip_code_prefix
)
SELECT  customer_state,
        COUNT(*) AS orders,
        COUNT(*) FILTER (WHERE left_out) AS left_out,
        ROUND(100.0 * COUNT(*) FILTER (WHERE left_out) / COUNT(*), 2) AS left_out_pct,
        SUM(COUNT(*) FILTER (WHERE left_out)) OVER () AS all_left_out
FROM    flagged
GROUP BY customer_state
ORDER BY left_out_pct DESC;

-- Grain: summary of delivered one-seller orders whose customer state is DF.
-- Expected: orders = 2,056, left_out = 171, customer_no_point = 159 (M-29).
-- AI-drafted from the DF check record (minor, proposed), 1 Nov 2026.
WITH one_seller AS (
    SELECT  o.order_id,
            o.customer_id,
            MIN(i.seller_id) AS seller_id
    FROM    core.orders AS o
    JOIN    core.order_items AS i ON i.order_id = o.order_id
    WHERE   o.order_status = 'delivered'
      AND   o.order_delivered_customer_date IS NOT NULL
    GROUP BY o.order_id, o.customer_id
    HAVING  COUNT(DISTINCT i.seller_id) = 1
)
SELECT  COUNT(*) AS orders,
        COUNT(*) FILTER (WHERE gc.geolocation_zip_code_prefix IS NULL) AS customer_no_point,
        COUNT(*) FILTER (WHERE gc.near_pct < 80) AS customer_weak,
        COUNT(*) FILTER (WHERE ga.geolocation_zip_code_prefix IS NULL) AS seller_no_point,
        COUNT(*) FILTER (WHERE ga.near_pct < 80) AS seller_weak,
        COUNT(*) FILTER (WHERE ga.geolocation_zip_code_prefix IS NULL
                            OR gc.geolocation_zip_code_prefix IS NULL
                            OR ga.near_pct < 80
                            OR gc.near_pct < 80) AS left_out
FROM    one_seller AS os
JOIN    core.sellers AS s ON s.seller_id = os.seller_id
JOIN    core.customers AS c ON c.customer_id = os.customer_id
LEFT JOIN core.geo_agree AS ga ON ga.geolocation_zip_code_prefix = s.seller_zip_code_prefix
LEFT JOIN core.geo_agree AS gc ON gc.geolocation_zip_code_prefix = c.customer_zip_code_prefix
WHERE   c.customer_state = 'DF';

-- Grain: one row per DF customer zip prefix with no location.
-- Expected: all_orders = 159 on every row.
-- Structure AI-drafted from the DF check record (fill-in scaffold); blanks filled by me, 1 Nov 2026.
WITH one_seller AS (
        SELECT  o.order_id,
                o.customer_id,
                MIN(i.seller_id) AS seller_id
        FROM    core.orders AS o
        JOIN    core.order_items AS i ON i.order_id = o.order_id
        WHERE   o.order_status = 'delivered'
                AND o.order_delivered_customer_date IS NOT NULL
        GROUP BY o.order_id, o.customer_id
        HAVING  COUNT(DISTINCT i.seller_id) = 1
)
SELECT  c.customer_zip_code_prefix,
        COUNT(*) AS orders,
        SUM(COUNT(*)) OVER () AS all_orders
FROM    one_seller AS os
JOIN    core.customers AS c ON c.customer_id = os.customer_id
LEFT JOIN core.geo_agree AS gc
        ON gc.geolocation_zip_code_prefix = c.customer_zip_code_prefix
WHERE   c.customer_state = 'DF'
  AND   gc.geolocation_zip_code_prefix IS NULL
GROUP BY c.customer_zip_code_prefix
ORDER BY orders DESC;