-- Grain: input = one row per delivered order whose reviews differ in any way (the 189 of sql/36); output = one row of counts.
-- Expected: n_conflicting 189 (equal to n_delivered of sql/36) and n_late + n_on_time = 189. The split and the two averages were not known before the run; the run of 2026-11-16 gave 13 late, 176 on time, avg_lo_late 1.62 and avg_hi_late 3.69 (M-62).
-- Fails if: n_conflicting is not 189, or n_late + n_on_time is not n_conflicting (an is_late that is NULL would show up here).
-- Population: lowest and highest score of each order whose reviews differ in any way (the strict rule of M-06).
WITH rated AS (
    SELECT
        order_id,
        MIN(review_score) AS lo,
        MAX(review_score) AS hi
    FROM core.reviews
    GROUP BY order_id
    HAVING MIN(review_score) <> MAX(review_score)
),

-- Delivered conflicting orders only: the inner join to core.v_delivered drops the 13 that are not delivered and brings the late flag.
conf AS (
    SELECT
        r.lo,
        r.hi,
        v.is_late
    FROM rated AS r
    JOIN core.v_delivered AS v ON v.order_id = r.order_id
)

-- n_late and n_on_time split the total; avg_lo_late and avg_hi_late are the average lowest and highest score of the late ones.
SELECT
    COUNT(*) AS n_conflicting,
    COUNT(*) FILTER (WHERE is_late) AS n_late,
    COUNT(*) FILTER (WHERE NOT is_late) AS n_on_time,
    ROUND(AVG(lo) FILTER (WHERE is_late), 2) AS avg_lo_late,
    ROUND(AVG(hi) FILTER (WHERE is_late), 2) AS avg_hi_late
FROM conf;
