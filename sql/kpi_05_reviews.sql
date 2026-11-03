-- Layout AI-drafted from M-05 to M-08 (Claude's example on different data); I filled in the names.
-- Grain: input = one row per order; output = one row.
-- Expected: 96,470 orders.
WITH base AS (
    SELECT  order_id, 
            order_delivered_customer_date::date > order_estimated_delivery_date::date AS is_late
    FROM core.orders
    WHERE order_status = 'delivered' AND order_delivered_customer_date IS NOT NULL
),
rev AS (
    SELECT  order_id,
            MIN(review_score) AS lo,
            MAX(review_score) AS hi
    FROM core.reviews
    GROUP BY order_id
),
lab AS (
    SELECT  b.order_id,
            b.is_late,
            r.lo AS review_score,
            CASE
                WHEN r.order_id IS NULL THEN 'no_score'
                WHEN r.lo <> r.hi THEN 'conflicting'
                ELSE 'usable'
            END AS grp
    FROM base AS b
    LEFT JOIN rev AS r ON r.order_id = b.order_id
)
SELECT  COUNT(*) AS n_orders,
        COUNT(*) FILTER (WHERE grp = 'no_score') AS n_no_score,
        COUNT(*) FILTER (WHERE grp = 'conflicting') AS n_conflicting,
        COUNT(*) FILTER (WHERE grp = 'usable') AS n_usable,
        ROUND(AVG(review_score) FILTER (WHERE grp = 'usable'), 3) AS k8_avg_score,
        ROUND(100.0 * COUNT(*) FILTER (WHERE grp = 'usable' AND review_score <= 2)
                / COUNT(*) FILTER (WHERE grp = 'usable'), 2) AS k9_pct_1_2,
        ROUND(AVG(review_score) FILTER (WHERE grp = 'usable' AND NOT is_late) 
            - AVG(review_score) FILTER (WHERE grp = 'usable' AND is_late), 3) AS k10_gap
FROM lab;

-- Layout AI-drafted from D-13 and M-24 (Claude's example on different data); I filled in the names.
-- Grain: input = one row per order; output = one row per group.
-- Expected: 96,470 orders.
WITH base AS (
    SELECT  order_id, 
            order_delivered_customer_date::date > order_estimated_delivery_date::date AS is_late,
            order_delivered_customer_date::date AS delivered_day
    FROM core.orders
    WHERE order_status = 'delivered' AND order_delivered_customer_date IS NOT NULL
),
rev AS (
    SELECT  r.order_id,
            MIN(r.review_score) AS lo,
            MAX(r.review_score) AS hi,
            BOOL_OR(r.review_creation_date::date < b.delivered_day) AS any_early
    FROM core.reviews AS r
    JOIN base AS b ON b.order_id = r.order_id
    GROUP BY r.order_id
),
lab AS (
    SELECT  CASE
                WHEN r.order_id IS NULL OR r.lo <> r.hi THEN 'left_out'
                WHEN NOT b.is_late THEN 'c_on_time'
                WHEN r.any_early THEN 'a_late_waiting'
                ELSE 'b_late_after'
            END AS grp,
            r.lo AS review_score
    FROM base AS b
    LEFT JOIN rev AS r ON r.order_id = b.order_id
)
SELECT  grp,
        COUNT(*) AS n_orders,
        ROUND(AVG(review_score) FILTER (WHERE grp <> 'left_out'), 3) AS avg_scores,
        SUM(COUNT(*)) OVER () AS total
FROM lab
GROUP BY grp
ORDER BY grp;