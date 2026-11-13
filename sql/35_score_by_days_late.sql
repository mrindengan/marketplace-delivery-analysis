-- Task 7: review score by days-late bucket (D-28 edges; K8 = mean score, K9 = share of 1 and 2 stars, S2 = share created before delivery).
-- Grain: input = one row per delivered order; reviews are collapsed to one row per order; output = one row per bucket plus a total row (8 rows).
-- Expected: n_orders 89,936 / 3,672 / 1,478 / 669 / 316 / 154 / 245, total 96,470; n_left_out 669 / 77 / 35 / 25 / 9 / 7 / 13, total 835;
--           n_scored 89,267 / 3,595 / 1,443 / 644 / 307 / 147 / 232, total 95,635; the total row has k8_avg 4.158 and k9_pct 12.77; no z_unexpected row.
-- Fails if: any count differs, n_left_out + n_scored is not n_orders in a row, or a z_unexpected row appears.
WITH base AS (
    -- d = days late (D-07); delivered_day = the delivery date, to compare with the review creation date.
    SELECT  order_id,
            order_delivered_customer_date::date - order_estimated_delivery_date::date AS d,
            order_delivered_customer_date::date AS delivered_day
    FROM core.v_delivered
),
rev AS (
    -- One row per order that has a review: lowest and highest score (lo = hi means one clear score, M-05, M-06)
    -- and any_early = at least one review created on a day before the delivery day.
    SELECT  r.order_id,
            MIN(r.review_score) AS lo,
            MAX(r.review_score) AS hi,
            BOOL_OR(r.review_creation_date::date < b.delivered_day) AS any_early
    FROM core.reviews AS r
    JOIN base AS b ON b.order_id = r.order_id
    GROUP BY r.order_id
),
lab AS (
    -- D-28 buckets: round weeks plus one on-time row. The LEFT JOIN keeps orders with no review (lo is NULL),
    -- so the bucket counts still add up to 96,470.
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
            r.lo, r.hi, r.any_early
    FROM base AS b
    LEFT JOIN rev AS r ON r.order_id = b.order_id
)
-- ROLLUP adds the total row, where grp is NULL; COALESCE names it 'total'.
-- n_left_out = no review or conflicting scores; n_scored = one clear score; the two add up to n_orders.
-- k8_avg = mean score (K8); k9_pct = share of 1 and 2 stars (K9); s2_pct = share of scored orders whose review was created before the delivery day.
-- NULLIF avoids a division by zero.
SELECT  COALESCE(grp, 'total') AS bucket,
        COUNT(*) AS n_orders,
        COUNT(*) FILTER (WHERE lo IS NULL OR lo <> hi) AS n_left_out,
        COUNT(*) FILTER (WHERE lo = hi) AS n_scored,
        ROUND(AVG(lo) FILTER (WHERE lo = hi), 3) AS k8_avg,
        ROUND(100.0 * COUNT(*) FILTER (WHERE lo = hi AND lo <= 2)
                / NULLIF(COUNT(*) FILTER(WHERE lo = hi), 0), 2) AS k9_pct,
        ROUND(100.0 * COUNT(*) FILTER (WHERE lo = hi AND any_early)
                / NULLIF(COUNT(*) FILTER(WHERE lo = hi), 0), 1) AS s2_pct
FROM lab
GROUP BY ROLLUP (grp)
ORDER BY bucket;