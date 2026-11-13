-- Counts per day late of orders, scored orders and reviews written before delivery (Task 7; input to D-28).
-- Grain: input = one row per delivered order; reviews are collapsed to one row per order; output = one row per days_late (0 to 36).
-- Expected: 37 rows (0 = on time or early, 36 = 36 days or more); the sum of n_orders is 96,470 and the sum of n_scored is 95,635;
--           in every row n_ans_before <= n_early_rev <= n_scored <= n_orders.
-- Fails if: a sum differs, or a column is larger than the one to its left.
WITH base AS (
    -- d = days late (D-07); delivered_day = the delivery date, to compare with the review dates.
    SELECT  order_id,
            order_delivered_customer_date::date - order_estimated_delivery_date::date AS d,
            order_delivered_customer_date::date AS delivered_day
    FROM core.v_delivered
),
rev AS (
    -- One row per order that has a review. lo and hi = lowest and highest score; lo = hi means one clear score (M-05, M-06).
    -- any_early / any_ans_before = at least one review created / answered on a day before the delivery day (BOOL_OR over the order's reviews).
    SELECT  r.order_id,
            MIN(r.review_score) AS lo,
            MAX(r.review_score) AS hi,
            BOOL_OR(r.review_creation_date::date < b.delivered_day) AS any_early,
            BOOL_OR(r.review_answer_timestamp::date < b.delivered_day) AS any_ans_before
    FROM core.reviews AS r
    JOIN base AS b ON b.order_id = r.order_id
    GROUP BY r.order_id
)
-- days_late: 0 = on time or early, 1 to 35 = that many days late, 36 = 36 or more.
SELECT  GREATEST(LEAST(b.d, 36), 0) AS days_late,
        COUNT(*) AS n_orders,
        COUNT(*) FILTER (WHERE r.lo = r.hi) AS n_scored,
        COUNT(*) FILTER (WHERE r.lo = r.hi AND r.any_early) AS n_early_rev,
        COUNT(*) FILTER (WHERE r.lo = r.hi AND r.any_ans_before) AS n_ans_before
FROM base AS b
-- LEFT JOIN keeps orders without a review in n_orders. Their lo is NULL, so FILTER (WHERE r.lo = r.hi) skips them (NULL is not true).
LEFT JOIN rev AS r ON r.order_id = b.order_id
GROUP BY 1
ORDER BY 1;