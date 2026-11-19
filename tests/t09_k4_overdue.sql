-- Grain: input = one row per purchase month (K4, all orders, any status); output = one row of totals, only when a total is not the recorded one (0 rows = pass).
-- Expected: 0 rows. Recorded: the monthly table has 25 rows adding to 99,441 orders and 2,961 overdue; 2 rows flagged insignificant (September and October 2018); 0 unexpected (kpi_02; D-08, M-54, M-55).
-- Fails if: a row comes back; it shows the actual totals. n_unexpected above 0 means a month has no flag rule.
-- AI-drafted from M-65 at my request (query written by Claude; I read it and ran it).
WITH snap AS (
    -- The K4 snapshot: the latest of the four event columns (M-54).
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
        ) AS overdue
    FROM core.orders AS o
    CROSS JOIN snap AS s
    GROUP BY 1
),

-- Flag as in kpi_02 (M-55); z_unexpected must stay 0.
flagged AS (
    SELECT
        month,
        total,
        overdue,
        CASE
            WHEN month < date '2018-09-01' THEN 'ok'
            WHEN month BETWEEN date '2018-09-01' AND date '2018-10-01' THEN 'insignificant'
            ELSE 'z_unexpected'
        END AS flag
    FROM k4
),

totals AS (
    SELECT
        COUNT(*) AS n_months,
        SUM(total) AS n_orders,
        SUM(overdue) AS n_overdue,
        COUNT(*) FILTER (WHERE flag = 'insignificant') AS n_insignificant,
        COUNT(*) FILTER (WHERE flag = 'z_unexpected') AS n_unexpected
    FROM flagged
)

SELECT *
FROM totals
WHERE
    n_months <> 25
    OR n_orders <> 99441
    OR n_overdue <> 2961
    OR n_insignificant <> 2
    OR n_unexpected <> 0;
