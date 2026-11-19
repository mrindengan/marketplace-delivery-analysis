-- Query 1: profile card of days late (Task 7; input to D-28).
-- Grain: input = one row per delivered order (core.v_delivered); output = one row.
-- Expected: n = n_d = 96,470; n_late = 6,534; med = -12 (the median order is 12 days early); the upper fence is 8 days and flags 38.7% of the late orders.
-- Fails if: n is not 96,470, n_d is below n (an order without a date), or n_late is not 6,534.
WITH base AS (
    -- d = days late by calendar day (D-07): delivered date minus promised date; below 0 = early.
    SELECT
        order_id,
        order_delivered_customer_date::date - order_estimated_delivery_date::date AS d
    FROM core.v_delivered
),

q AS (
    -- Quartiles of d over all delivered orders.
    SELECT
        PERCENTILE_CONT(0.25) WITHIN GROUP (ORDER BY d) AS q1,
        PERCENTILE_CONT(0.50) WITHIN GROUP (ORDER BY d) AS med,
        PERCENTILE_CONT(0.75) WITHIN GROUP (ORDER BY d) AS q3
    FROM base
),

f AS (
    -- IQR fences: Q1 - 1.5*IQR and Q3 + 1.5*IQR, the whisker ends of a box plot. They size and flag the tails; no row is dropped.
    SELECT
        q1,
        med,
        q3,
        q3 - q1 AS iqr,
        q1 - 1.5 * (q3 - q1) AS fence_lo,
        q3 + 1.5 * (q3 - q1) AS fence_hi
    FROM q
)

-- n = all orders; n_d = orders with a d value (COUNT(col) skips NULL); n_late = d above 0.
-- lo and hi here are the smallest and largest d (not the review lo and hi of sql/33 and sql/35).
-- n_below / n_above = orders outside the fences (flag only).
SELECT
    COUNT(*) AS n,
    COUNT(b.d) AS n_d,
    COUNT(*) FILTER (WHERE b.d > 0) AS n_late,
    MIN(b.d) AS lo,
    MAX(b.d) AS hi,
    f.q1,
    f.med,
    f.q3,
    f.iqr,
    f.fence_lo,
    f.fence_hi,
    COUNT(*) FILTER (WHERE b.d < f.fence_lo) AS n_below,
    COUNT(*) FILTER (WHERE b.d > f.fence_hi) AS n_above
FROM base AS b
CROSS JOIN f
GROUP BY f.q1, f.med, f.q3, f.iqr, f.fence_lo, f.fence_hi;

-- Query 2: late orders per day late, 1-day bins; the row 36 holds 36 days or more.
-- Grain: input = one row per delivered order; output = one row per days_late value (1 to 36).
-- Expected: 36 rows; the sum of n is 6,534 (= n_late of query 1).
-- Fails if: the row count is not 36 or the sum of n is not 6,534.
WITH base AS (
    -- d = days late (D-07), as in query 1.
    SELECT
        order_id,
        order_delivered_customer_date::date - order_estimated_delivery_date::date AS d
    FROM core.v_delivered
)

-- LEAST(d, 36) lumps 36 days or more into one row (the far tail is thin).
SELECT
    LEAST(d, 36) AS days_late,
    COUNT(*) AS n
FROM base
-- Late orders only; on time or early gets its own row in D-28.
WHERE d > 0
GROUP BY 1
ORDER BY 1;
