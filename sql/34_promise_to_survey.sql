-- Timing check M-52: days from the promised date to the first survey and to the first answer, per D-28 bucket.
-- Grain: input = one row per delivered order; reviews are collapsed to one row per scored order; output = one row per bucket.
-- Expected: 7 rows; n = 89,267 / 3,595 / 1,443 / 644 / 307 / 147 / 232 (total 95,635); no z_unexpected row;
--           the median of s is 2 days in every late bucket and the median of a is 4 days in every bucket from 8 days up.
-- Fails if: n differs, a z_unexpected row appears, or the medians for 15 days late and up have a range above 7 days (the M-52 reading rule).
WITH base AS (
    -- d = days late (D-07); the promised date is kept to count days from the promise.
    SELECT  order_id,
            order_delivered_customer_date::date - order_estimated_delivery_date::date AS d,
            order_estimated_delivery_date::date
    FROM core.v_delivered
),
rev AS (
    -- Scored orders only (HAVING MIN = MAX: one clear score, M-05, M-06).
    -- first_written / first_answered = earliest survey creation day / earliest answer day of the order.
    SELECT  order_id,
            MIN(review_creation_date::date) AS first_written,
            MIN(review_answer_timestamp::date) AS first_answered
    FROM core.reviews
    GROUP BY order_id
    HAVING MIN(review_score) = MAX(review_score)
),
lab AS (
    -- D-28 buckets (same CASE as sql/35). s / a = days from the promised date to the first survey creation / first answer; negative = before the promise.
    SELECT  CASE
                WHEN b.d <= 0 THEN '0_on_time_or_early'
                WHEN b.d <= 7 THEN '1_d01_07'
                WHEN b.d <= 14 THEN '2_d08_14'
                WHEN b.d <= 21 THEN '3_d15_21'
                WHEN b.d <= 28 THEN '4_d22_28'
                WHEN b.d <= 35 THEN '5_d29_35'
                WHEN b.d >= 36 THEN '6_d36_plus'
                -- z_unexpected must stay at 0 rows.
                ELSE 'z_unexpected'
            END AS grp,
            r.first_written - b.order_estimated_delivery_date::date AS s,
            r.first_answered - b.order_estimated_delivery_date::date AS a
    FROM base AS b
    JOIN rev AS r ON r.order_id = b.order_id
)
-- Quartiles (q1, med, q3) of s and of a per bucket.
SELECT  grp,
        COUNT(*) AS n,
        PERCENTILE_CONT(0.25) WITHIN GROUP (ORDER BY s) AS s_q1,
        PERCENTILE_CONT(0.50) WITHIN GROUP (ORDER BY s) AS s_med,
        PERCENTILE_CONT(0.75) WITHIN GROUP (ORDER BY s) AS s_q3,
        PERCENTILE_CONT(0.25) WITHIN GROUP (ORDER BY a) AS a_q1,
        PERCENTILE_CONT(0.50) WITHIN GROUP (ORDER BY a) AS a_med,
        PERCENTILE_CONT(0.75) WITHIN GROUP (ORDER BY a) AS a_q3
FROM lab
GROUP BY grp
ORDER BY grp;