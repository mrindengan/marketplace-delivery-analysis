-- Grain: input = one row per delivered order (population as in sql/kpi_05); output = one row of counts and KPI values, only when one is not the recorded one (0 rows = pass).
-- Expected: 0 rows. Recorded: 96,470 delivered orders split into 646 with no review, 189 conflicting and 95,635 usable, 0 unexpected; K8 4.158, K9 12.77, K10 gap 2.021 (M-05, M-06, M-08, M-53; kpi_dictionary).
-- Fails if: a row comes back; it shows the actual counts and KPI values. n_unexpected above 0 means an order is in no group.
-- AI-drafted from M-65 at my request (query written by Claude; I read it and ran it).
WITH base AS (
    SELECT
        order_id,
        order_delivered_customer_date::date > order_estimated_delivery_date::date AS is_late
    FROM core.orders
    WHERE
        order_status = 'delivered'
        AND order_delivered_customer_date IS NOT NULL
),

rev AS (
    SELECT
        order_id,
        MIN(review_score) AS lo,
        MAX(review_score) AS hi
    FROM core.reviews
    GROUP BY order_id
),

-- Label: no_score = no review; conflicting = reviews differ; usable = one score; z_unexpected must stay 0.
lab AS (
    SELECT
        b.order_id,
        b.is_late,
        r.lo AS review_score,
        CASE
            WHEN r.order_id IS NULL THEN 'no_score'
            WHEN r.lo <> r.hi THEN 'conflicting'
            WHEN r.lo IS NOT NULL THEN 'usable'
            ELSE 'z_unexpected'
        END AS grp
    FROM base AS b
    LEFT JOIN rev AS r ON r.order_id = b.order_id
),

totals AS (
    SELECT
        COUNT(*) AS n_orders,
        COUNT(*) FILTER (WHERE grp = 'no_score') AS n_no_score,
        COUNT(*) FILTER (WHERE grp = 'conflicting') AS n_conflicting,
        COUNT(*) FILTER (WHERE grp = 'usable') AS n_usable,
        COUNT(*) FILTER (WHERE grp = 'z_unexpected') AS n_unexpected,
        ROUND(AVG(review_score) FILTER (WHERE grp = 'usable'), 3) AS k8_avg_score,
        ROUND(
            100.0 * COUNT(*) FILTER (WHERE grp = 'usable' AND review_score <= 2)
            / COUNT(*) FILTER (WHERE grp = 'usable'), 2
        ) AS k9_pct_1_2,
        ROUND(
            AVG(review_score) FILTER (WHERE grp = 'usable' AND NOT is_late)
            - AVG(review_score) FILTER (WHERE grp = 'usable' AND is_late), 3
        ) AS k10_gap
    FROM lab
)

SELECT *
FROM totals
WHERE
    n_orders <> 96470
    OR n_no_score <> 646
    OR n_conflicting <> 189
    OR n_usable <> 95635
    OR n_unexpected <> 0
    OR k8_avg_score <> 4.158
    OR k9_pct_1_2 <> 12.77
    OR k10_gap <> 2.021;
