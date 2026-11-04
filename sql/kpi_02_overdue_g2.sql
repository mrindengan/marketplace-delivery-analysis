-- Grain: one row per purchase month. Population: all orders, any status.
-- Expected: the rows add to 99,441 orders and 2,961 overdue (run 1 Nov).
WITH snap AS (
    SELECT  GREATEST(MAX(order_purchase_timestamp), 
            MAX(order_approved_at), 
            MAX(order_delivered_carrier_date),
            MAX(order_delivered_customer_date)) AS cut_off
    FROM core.orders
)
SELECT  DATE_TRUNC('month', o.order_purchase_timestamp)::date AS month,
        COUNT(*) AS total,
        COUNT(*) FILTER (WHERE o.order_delivered_customer_date IS NULL 
                        AND o.order_estimated_delivery_date < s.cut_off) AS overdue,
        ROUND(100.0 * COUNT(*) FILTER (WHERE o.order_delivered_customer_date IS NULL 
                        AND o.order_estimated_delivery_date < s.cut_off) / COUNT(*), 2) AS overdue_pct
FROM core.orders AS o
CROSS JOIN snap as s
GROUP BY 1
ORDER BY 1;