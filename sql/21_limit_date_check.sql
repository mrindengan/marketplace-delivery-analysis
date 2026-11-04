-- Grain: input = one row per item; output = one row per group of orders.
-- Expected: at most 336 (sql/06 check 10b, all statuses and sellers); fewer after delivered and single-seller; n_late is at most n in every row.
WITH l AS (
    SELECT  i.order_id,
            MIN(i.shipping_limit_date) AS first_due,
            MAX(i.shipping_limit_date) AS last_due,
            MAX(o.order_delivered_carrier_date) AS handed_at,
            BOOL_OR(o.order_delivered_customer_date::date > o.order_estimated_delivery_date::date) AS is_late  -- AI-drafted from D-07 and M-38
    FROM core.order_items AS i
    JOIN core.orders AS o ON o.order_id = i.order_id
    WHERE o.order_status = 'delivered'
        AND o.order_delivered_customer_date IS NOT NULL
    GROUP BY i.order_id
    HAVING COUNT(DISTINCT i.shipping_limit_date) > 1
        AND COUNT(DISTINCT i.seller_id) = 1
)
SELECT  CASE
            WHEN handed_at IS NULL THEN 'd_no_carrier_date'
            WHEN handed_at <= first_due THEN 'a_before_first'
            WHEN handed_at <= last_due THEN 'b_between'
            ELSE 'c_after_last'
        END AS grp,
        COUNT(*) AS n,
        COUNT(*) FILTER (WHERE is_late) AS n_late,
        SUM(COUNT(*)) OVER () AS total
FROM l
GROUP BY grp
ORDER BY grp;

-- Query 2 (AI-drafted from M-38): why query 1 returns 0 rows.
-- Grain: input = one row per item; output = one row per group of orders.
-- Expected: total 336 (sql/06 check 10b, all statuses and sellers). Result (psql, 2026-11-04): a_several_sellers 336, total 336 (M-39).
WITH m AS (
    SELECT  i.order_id,
            COUNT(DISTINCT i.seller_id) AS n_sellers,
            MAX(o.order_status)         AS status
    FROM core.order_items AS i
    JOIN core.orders AS o ON o.order_id = i.order_id
    GROUP BY i.order_id
    HAVING COUNT(DISTINCT i.shipping_limit_date) > 1
)
SELECT  CASE
            WHEN n_sellers > 1 THEN 'a_several_sellers'
            WHEN status = 'delivered' THEN 'b_one_seller_delivered'
            ELSE 'c_one_seller_other_status'
        END AS grp,
        COUNT(*) AS n,
        SUM(COUNT(*)) OVER () AS total
FROM m
GROUP BY grp
ORDER BY grp;
