-- Grain: input = one row per delivered order purchased Jan 2017 to Aug 2018; Query 1 = one row per purchase month; Query 2 = one row per time window; Check A = one row.
-- Expected: Query 1 has 20 rows; Check A gives 96,203 orders and 6,531 late (96,470 and 6,534 minus 2016's 267 and 3, M-103); Nov 2017 12.40% and Mar 2018 18.96% late (sql/kpi_01); no z_unexpected row. Any other number is a fail.
-- Query 1: one row per month
WITH base AS (
    SELECT
        DATE_TRUNC('month', d.order_purchase_timestamp)::date AS order_month,
        d.order_delivered_customer_date::date - d.order_purchase_timestamp::date AS days_taken,
        d.order_estimated_delivery_date::date - d.order_purchase_timestamp::date AS days_promised,
        d.is_late
    FROM core.v_delivered AS d
    WHERE
        d.order_purchase_timestamp >= date '2017-01-01'
        AND d.order_purchase_timestamp < date '2018-09-01'
)

SELECT
    b.order_month,
    COUNT(*) AS n_orders,
    COUNT(*) FILTER (WHERE b.is_late) AS n_late,
    ROUND(100.0 * COUNT(*) FILTER (WHERE b.is_late) / COUNT(*), 2) AS late_pct,
    PERCENTILE_CONT(0.5) WITHIN GROUP (ORDER BY b.days_taken) AS median_days,
    PERCENTILE_CONT(0.5) WITHIN GROUP (ORDER BY b.days_promised) AS median_promised
FROM base AS b
GROUP BY b.order_month
ORDER BY b.order_month;

-- Query 2: start against end (CASE ends in z_unexpected, must stay absent)
WITH base AS (
    SELECT
        DATE_TRUNC('month', d.order_purchase_timestamp)::date AS order_month,
        d.order_delivered_customer_date::date - d.order_purchase_timestamp::date AS days_taken,
        d.is_late
    FROM core.v_delivered AS d
    WHERE
        d.order_purchase_timestamp >= date '2017-01-01'
        AND d.order_purchase_timestamp < date '2018-09-01'
),

labelled AS (
    SELECT
        CASE
            WHEN b.order_month BETWEEN date '2017-01-01' AND date '2017-03-01' THEN 'a_start'
            WHEN b.order_month BETWEEN date '2018-06-01' AND date '2018-08-01' THEN 'b_end'
            WHEN b.order_month BETWEEN date '2017-04-01' AND date '2018-05-01' THEN 'c_middle'
            ELSE 'z_unexpected'
        END AS time_window,
        b.days_taken,
        b.is_late
    FROM base AS b
)

SELECT
    l.time_window,
    COUNT(*) AS n_orders,
    ROUND(100.0 * COUNT(*) FILTER (WHERE l.is_late) / COUNT(*), 2) AS late_pct,
    PERCENTILE_CONT(0.5) WITHIN GROUP (ORDER BY l.days_taken) AS median_days
FROM labelled AS l
GROUP BY l.time_window
ORDER BY l.time_window;

-- Check A: totals against the Expected line (96,203 orders, 6,531 late)
SELECT
    COUNT(*) AS n_orders,
    COUNT(*) FILTER (WHERE d.is_late) AS n_late
FROM core.v_delivered AS d
WHERE
    d.order_purchase_timestamp >= date '2017-01-01'
    AND d.order_purchase_timestamp < date '2018-09-01';
