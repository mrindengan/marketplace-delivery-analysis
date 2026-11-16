-- Grain: input = one row per order; output = one row per state.
-- Expected: 96,470 orders, 6,534 late.
-- Layout AI-drafted from D-21 and M-34 (Claude's example on different data); I filled in the names.
-- Reads core.v_delivered (M-66; edited by Claude Code, checked against the old file)
WITH d AS (
    SELECT  b.customer_state,
            x.order_delivered_customer_date::date AS delivered_day,
            x.order_estimated_delivery_date::date AS estimated_day
    FROM core.v_delivered AS x
    JOIN core.orders AS o ON o.order_id = x.order_id
    JOIN core.customers AS b ON b.customer_id = o.customer_id
),
c AS (
    SELECT  customer_state,
            COUNT(*) AS n,
            COUNT(*) FILTER (WHERE delivered_day > estimated_day) AS n_late
    FROM d
    GROUP BY customer_state
)
SELECT  customer_state,
        n,
        n_late,
        ROUND(100.0 * n_late / n, 2) AS late_pct,
        ROUND(100.0 * n_late / SUM(n_late) OVER (), 2) AS share_of_late,
        SUM(n) OVER () AS total_n,
        SUM(n_late) OVER () AS total_late,
        CASE WHEN n < 100 THEN 'small' END AS mark
FROM c
ORDER BY n_late DESC;