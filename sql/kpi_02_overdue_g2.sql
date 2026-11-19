-- Grain: one row per purchase month. Population: all orders, any status.
-- Expected: 25 rows that add to 99,441 orders and 2,961 overdue; flag is insignificant on 2 rows (2018-09-01 and 2018-10-01), ok on 23 and z_unexpected on 0 (run 13 Nov, M-55). Any other number is a fail.
-- snap: the K4 snapshot, the latest of the four event columns (2018-10-17 17:30:18, set by the purchase column; M-54).
WITH snap AS (
    SELECT
        GREATEST(
            MAX(order_purchase_timestamp),
            MAX(order_approved_at),
            MAX(order_delivered_carrier_date),
            MAX(order_delivered_customer_date)
        ) AS cut_off
    FROM core.orders
),

-- k4: one row per purchase month; overdue = no delivered date and a promised date before the snapshot (K4).
k4 AS (
    SELECT
        DATE_TRUNC('month', o.order_purchase_timestamp)::date AS month,
        COUNT(*) AS total,
        COUNT(
            *) FILTER (
            WHERE o.order_delivered_customer_date IS NULL
            AND o.order_estimated_delivery_date < s.cut_off
        ) AS overdue,
        ROUND(100.0 * COUNT(
            *) FILTER (
            WHERE o.order_delivered_customer_date IS NULL
            AND o.order_estimated_delivery_date < s.cut_off
        ) / COUNT(*
        ), 2) AS overdue_pct
    FROM core.orders AS o
    CROSS JOIN snap AS s
    GROUP BY 1
)

-- The flag marks the last two months as insignificant (16 and 4 orders; M-55). The rows stay in; the CASE names the months and uses no size rule; z_unexpected must stay 0.
SELECT
    month,
    total,
    overdue,
    overdue_pct,
    CASE
        WHEN month < date '2018-09-01' THEN 'ok'
        WHEN month BETWEEN date '2018-09-01' AND date '2018-10-01' THEN 'insignificant'
        ELSE 'z_unexpected'
    END AS flag
FROM k4
ORDER BY month;
