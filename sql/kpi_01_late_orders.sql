-- Grain: one row per order. Population: delivered orders with a delivered date (read from core.v_delivered).
-- Expected: 96,470 orders, 6,534 late, 89,936 on time, 7,826 late by exact timestamp, 6.77% (run 14 Nov 2026 on core.v_delivered, M-59).
WITH base AS (
    SELECT  order_id, 
            order_delivered_customer_date, 
            order_estimated_delivery_date, 
            order_delivered_customer_date::date AS delivered_day, 
            order_estimated_delivery_date::date AS estimated_day
    FROM core.v_delivered
)
SELECT  COUNT(*) AS total, 
        COUNT(*) FILTER (WHERE delivered_day > estimated_day) AS late, 
        COUNT(*) FILTER(WHERE delivered_day <= estimated_day) AS on_time,
        COUNT(*) FILTER(WHERE order_delivered_customer_date > order_estimated_delivery_date) AS late_by_time,
        ROUND(100.0 * COUNT(*) FILTER (WHERE delivered_day > estimated_day) / COUNT(*), 2) AS late_pct
FROM base;

-- Grain: one row per purchase month. Population: delivered orders with a delivered date (read from core.v_delivered).
-- Expected: the rows add to 96,470 orders and 6,534 late (run 14 Nov 2026 on core.v_delivered, M-59).
WITH base AS (
    SELECT  order_id,
            order_purchase_timestamp,
            order_delivered_customer_date::date AS delivered_day,
            order_estimated_delivery_date::date AS estimated_day
    FROM core.v_delivered
)
SELECT  DATE_TRUNC('month', order_purchase_timestamp)::date AS month,
        COUNT(*) AS total,
        COUNT(*) FILTER(WHERE delivered_day > estimated_day) AS late,
        ROUND(100.0 * COUNT(*) FILTER (WHERE delivered_day > estimated_day) / COUNT(*), 2) AS late_pct,
        SUM(COUNT(*)) OVER () AS all_months
FROM base
GROUP BY 1
ORDER BY 1;