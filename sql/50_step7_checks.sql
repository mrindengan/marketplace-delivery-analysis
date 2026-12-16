-- Grain: query 1 input = one row per delivered one-seller order (core.v_one_seller), grouped to one row per seller;
--   output = one row. Query 2 input = one row per delivered order (core.v_delivered) with its reviews collapsed to one
--   row per order; output = one row per review group, its late or on-time subtotal and a grand total (7 rows).
--   Query 3 input = one row per delivered late order of 22 days or more; output = one row per D-28 bucket (3 rows).
-- Expected: query 1: n_all 2,948 sellers and n_ranked 615 (M-147); ranked_orders 79,176 and ranked_late 5,436, pooled
--   rate 6.87% (sql/kpi_03). Fails if any of these differs.
--   Query 2: left_out 835; on time scored 89,267 with k8 4.292 and k9 9.23 (sql/35); late scored 6,368 (sql/35);
--   late while waiting k8 1.839 and late after arrival k8 3.529 (sql/kpi_05, D-13); grand total 96,470 orders, scored 95,635, k8 4.158, k9 12.77 (sql/35); no z_unexpected row.
--   Fails if any of these differs or a z_unexpected row appears.
--   Query 3: n_scored 307 / 147 / 232 for 22 to 28, 29 to 35 and 36 or more days late, k8 1.567 / 1.469 / 2.263
--   (sql/35, M-53). Fails if any differs. The other columns are new (no expected value): they describe, they test nothing.
-- Read-only Numbers-first checks for Step 7 (impact sizing), written and run by Claude Code at Matthew's request
--   ("Closed, write and run", 10 Dec 2026). Held back on purpose: the late orders each top-N choice would remove,
--   and any lever size by state or category; their rules are stated before those numbers are seen.

-- Query 1: the median seller late rate on two bases (decision 2 of the Step 7 list).
-- s = one row per seller with at least one delivered one-seller order: its orders and late orders (K5 parts, D-06).
WITH s AS (
    SELECT
        seller_id,
        COUNT(*) AS n_orders,
        COUNT(*) FILTER (WHERE is_late) AS n_late
    FROM core.v_one_seller
    GROUP BY seller_id
),

-- rate = the seller's K5 late rate as a fraction; ranked = at least 30 orders (D-09, D-27).
r AS (
    SELECT
        n_orders,
        n_late,
        n_late::numeric / n_orders AS rate,
        n_orders >= 30 AS ranked
    FROM s
)

-- Medians and quartiles are of the per-seller rates (each seller counts once), shown in percent.
-- The pooled rate adds the late orders of all ranked sellers and divides by their orders (each order counts once).
SELECT
    COUNT(*) AS n_all,
    COUNT(*) FILTER (WHERE ranked) AS n_ranked,
    SUM(n_orders) FILTER (WHERE ranked) AS ranked_orders,
    SUM(n_late) FILTER (WHERE ranked) AS ranked_late,
    ROUND(100.0 * SUM(n_late) FILTER (WHERE ranked) / SUM(n_orders) FILTER (WHERE ranked), 2) AS ranked_pooled_pct,
    -- PERCENTILE_CONT returns a double; ROUND with decimals needs numeric, hence the cast.
    ROUND(
        (100 * PERCENTILE_CONT(0.25) WITHIN GROUP (ORDER BY rate) FILTER (WHERE ranked))::numeric, 2
    ) AS ranked_p25_pct,
    ROUND(
        (100 * PERCENTILE_CONT(0.5) WITHIN GROUP (ORDER BY rate) FILTER (WHERE ranked))::numeric, 2
    ) AS ranked_median_pct,
    ROUND(
        (100 * PERCENTILE_CONT(0.75) WITHIN GROUP (ORDER BY rate) FILTER (WHERE ranked))::numeric, 2
    ) AS ranked_p75_pct,
    ROUND((100 * PERCENTILE_CONT(0.5) WITHIN GROUP (ORDER BY rate))::numeric, 2) AS all_median_pct,
    COUNT(*) FILTER (WHERE n_late = 0) AS n_all_zero_late,
    COUNT(*) FILTER (WHERE ranked AND n_late = 0) AS n_ranked_zero_late
FROM r;

-- Query 2: K8 and K9 for on-time and late orders, late split by review timing (D-13), for decisions 6 and 7.
-- base = every delivered order, its late flag (D-07) and its delivery day.
WITH base AS (
    SELECT
        order_id,
        is_late,
        order_delivered_customer_date::date AS delivered_day
    FROM core.v_delivered
),

-- rev = one row per reviewed order: lowest and highest score (lo = hi is one clear score, M-05, M-06)
-- and any_early = a review created on a day before the delivery day (D-13, as in sql/kpi_05).
rev AS (
    SELECT
        r.order_id,
        MIN(r.review_score) AS lo,
        MAX(r.review_score) AS hi,
        BOOL_OR(r.review_creation_date::date < b.delivered_day) AS any_early
    FROM core.reviews AS r
    INNER JOIN base AS b ON r.order_id = b.order_id
    GROUP BY r.order_id
),

-- One label per order; the first WHEN that is true wins. The LEFT JOIN keeps orders with no review (lo is NULL).
lab AS (
    SELECT
        r.lo,
        CASE
            WHEN r.lo IS NULL OR r.lo <> r.hi THEN 'left_out'
            WHEN NOT b.is_late THEN 'on_time'
            WHEN b.is_late THEN 'late'
            ELSE 'z_unexpected'  -- must stay at 0 rows
        END AS side,
        CASE
            WHEN r.lo IS NULL OR r.lo <> r.hi THEN 'left_out'
            WHEN NOT b.is_late THEN 'on_time'
            WHEN r.any_early THEN 'late_while_waiting'
            WHEN NOT r.any_early THEN 'late_after_arrival'
            ELSE 'z_unexpected'  -- must stay at 0 rows
        END AS grp
    FROM base AS b
    LEFT JOIN rev AS r ON b.order_id = r.order_id
)

-- ROLLUP gives each (side, grp) row, a subtotal per side (grp NULL) and the grand total (both NULL).
-- k8 = mean score; k9_pct = share of 1 and 2 stars; both on scored orders only (left_out rows show NULL).
SELECT
    COALESCE(side, 'total') AS side,
    COALESCE(grp, 'all') AS grp,
    COUNT(*) AS n_orders,
    COUNT(*) FILTER (WHERE side <> 'left_out') AS n_scored,
    ROUND(AVG(lo) FILTER (WHERE side <> 'left_out'), 3) AS k8,
    ROUND(
        100.0 * COUNT(*) FILTER (WHERE side <> 'left_out' AND lo <= 2)
        / NULLIF(COUNT(*) FILTER (WHERE side <> 'left_out'), 0), 2
    ) AS k9_pct
FROM lab
GROUP BY ROLLUP (side, grp)
ORDER BY side, grp;

-- Query 3: a profile of the far D-28 buckets, to look for the cause of the 36 or more rebound (M-53, decision 8).
-- base = late delivered orders of 22 days or more, with their bucket, seller, customer state and one-seller flag.
WITH base AS (
    SELECT
        f.order_id,
        f.days_late,
        f.customer_state,
        f.seller_id,
        f.is_one_seller,
        d.order_delivered_customer_date AS delivered_at,
        CASE
            WHEN f.days_late BETWEEN 22 AND 28 THEN '4_d22_28'
            WHEN f.days_late BETWEEN 29 AND 35 THEN '5_d29_35'
            WHEN f.days_late >= 36 THEN '6_d36_plus'
            ELSE 'z_unexpected'  -- must stay at 0 rows
        END AS bucket
    FROM core.v_order_fact AS f
    INNER JOIN core.v_delivered AS d ON f.order_id = d.order_id
    WHERE f.days_late >= 22
),

-- rev = one row per reviewed order: one clear score, and whether any review was answered after the delivery time.
rev AS (
    SELECT
        r.order_id,
        MIN(r.review_score) AS lo,
        MAX(r.review_score) AS hi,
        BOOL_OR(r.review_answer_timestamp > b.delivered_at) AS any_answer_after
    FROM core.reviews AS r
    INNER JOIN base AS b ON r.order_id = b.order_id
    GROUP BY r.order_id
),

-- sc = scored orders only (one clear score), the population of K8 in sql/35.
sc AS (
    SELECT
        b.bucket,
        b.days_late,
        b.customer_state,
        b.seller_id,
        b.is_one_seller,
        r.lo AS score,
        r.any_answer_after
    FROM base AS b
    INNER JOIN rev AS r ON b.order_id = r.order_id
    WHERE r.lo = r.hi
),

-- Biggest single seller and single state per bucket: their share of the bucket's scored orders (concentration).
-- Multi-seller orders have no seller_id here, so they are left out of the seller count only.
top_seller AS (
    SELECT
        bucket,
        MAX(n) AS top_seller_n
    FROM (
        SELECT
            bucket,
            seller_id,
            COUNT(*) AS n
        FROM sc
        WHERE seller_id IS NOT NULL
        GROUP BY bucket, seller_id
    ) AS x
    GROUP BY bucket
),

top_state AS (
    SELECT
        bucket,
        MAX(n) AS top_state_n
    FROM (
        SELECT
            bucket,
            customer_state,
            COUNT(*) AS n
        FROM sc
        GROUP BY bucket, customer_state
    ) AS y
    GROUP BY bucket
)

-- One row per bucket. pct_answer_after = scored orders with a review answered after the delivery time.
-- pct_5_star = share of 5-star scores (to see whether the rebound comes from the top of the scale).
SELECT
    sc.bucket,
    COUNT(*) AS n_scored,
    ROUND(AVG(sc.score), 3) AS k8,
    ROUND(100.0 * COUNT(*) FILTER (WHERE sc.score <= 2) / COUNT(*), 2) AS k9_pct,
    ROUND(100.0 * COUNT(*) FILTER (WHERE sc.score = 5) / COUNT(*), 2) AS pct_5_star,
    ROUND(100.0 * COUNT(*) FILTER (WHERE sc.any_answer_after) / COUNT(*), 1) AS pct_answer_after,
    PERCENTILE_CONT(0.5) WITHIN GROUP (ORDER BY sc.days_late) AS median_days_late,
    MAX(sc.days_late) AS max_days_late,
    ROUND(100.0 * COUNT(*) FILTER (WHERE NOT sc.is_one_seller) / COUNT(*), 1) AS pct_multi_seller,
    COUNT(DISTINCT sc.seller_id) AS n_sellers,
    ROUND(100.0 * MAX(ts.top_seller_n) / COUNT(*), 1) AS top_seller_pct,
    COUNT(DISTINCT sc.customer_state) AS n_states,
    ROUND(100.0 * MAX(tt.top_state_n) / COUNT(*), 1) AS top_state_pct
FROM sc
INNER JOIN top_seller AS ts ON sc.bucket = ts.bucket
INNER JOIN top_state AS tt ON sc.bucket = tt.bucket
GROUP BY sc.bucket
ORDER BY sc.bucket;

-- Query 4 (added 2026-12-11, after D-29 to D-31): how many of the top 33 sellers (D-31) already have a late rate
--   under the target (D-30), for decision 4 of the Step 7 list. A count only: no late orders saved are computed here.
-- Grain: input = one row per delivered one-seller order (core.v_one_seller); output = one row.
-- Expected: n_ranked 615; n_top 33 (M-51, l_complete); top_share_pct 31.33 (M-51); median_pct 5.56 (query 1).
--   Fails if any of these differs. n_top_below, median_own_pct and n_top_below_own are new (no expected value).
-- s = one row per seller: orders, late orders (K5) and the seller's own late orders by calendar day (D-24, D-29).
WITH s AS (
    SELECT
        seller_id,
        COUNT(*) AS n_orders,
        COUNT(*) FILTER (WHERE is_late) AS n_late,
        COUNT(*) FILTER (
            WHERE is_late AND order_delivered_carrier_date::date > due::date
        ) AS n_own
    FROM core.v_one_seller
    GROUP BY seller_id
),

-- rk = the 615 ranked sellers (D-09); top = more than 29 late orders, the 33 of D-31 (M-50).
rk AS (
    SELECT
        n_orders,
        n_late,
        n_own,
        n_late::numeric / n_orders AS rate,
        n_own::numeric / n_orders AS rate_own,
        n_late > 29 AS top
    FROM s
    WHERE n_orders >= 30
),

-- m = the two targets: the median K5 rate (D-30) and the median own rate (Y of D-29), each over the 615.
m AS (
    SELECT
        PERCENTILE_CONT(0.5) WITHIN GROUP (ORDER BY rate) AS med,
        PERCENTILE_CONT(0.5) WITHIN GROUP (ORDER BY rate_own) AS med_own
    FROM rk
),

-- a = all late delivered orders (6,534), the denominator of the share.
a AS (
    SELECT COUNT(*) AS all_late
    FROM core.v_delivered
    WHERE is_late
)

-- m and a have one row each, so the CROSS JOINs only put the targets and the total beside every seller.
SELECT
    COUNT(*) AS n_ranked,
    COUNT(*) FILTER (WHERE rk.top) AS n_top,
    ROUND(100.0 * SUM(rk.n_late) FILTER (WHERE rk.top) / MAX(a.all_late), 2) AS top_share_pct,
    ROUND((100 * MAX(m.med))::numeric, 2) AS median_pct,
    COUNT(*) FILTER (WHERE rk.top AND rk.rate < m.med) AS n_top_below,
    ROUND((100 * MAX(m.med_own))::numeric, 2) AS median_own_pct,
    COUNT(*) FILTER (WHERE rk.top AND rk.rate_own < m.med_own) AS n_top_below_own
FROM rk
CROSS JOIN m
CROSS JOIN a;

-- Query 5 (added 2026-12-11, decision 8 of the Step 7 list): do odd dates explain the 36 or more rebound (M-53)?
-- Grain: input = one row per delivered late order of 22 days or more, scored (one clear score), as query 3;
--   output = one row per D-28 bucket (3 rows).
-- Expected: n_scored 307 / 147 / 232 and k8 1.567 / 1.469 / 2.263 (query 3, sql/35). Fails if any differs.
-- Reading rule, fixed in this file before the query was first run (Claude's proposal, 2026-12-11): the odd dates explain
--   the rebound only if k8_clean of the 36 or more bucket (its orders without any odd date) is 1.669 or lower, the highest
--   K8 of the buckets from 8 to 35 days late (M-53). Otherwise the cause stays unknown and becomes a README limit.
-- Odd dates: flag_a = delivered to the customer before the carrier hand-over (D-12 (a)); flag_b = carrier hand-over before
--   the approval (D-12 (b)); odd_due = a shipping deadline before the approval or more than 46 days after it (D-24, M-40;
--   one-seller orders only, since multi-seller orders have no single deadline here).
WITH base AS (
    SELECT
        f.order_id,
        CASE
            WHEN f.days_late BETWEEN 22 AND 28 THEN '4_d22_28'
            WHEN f.days_late BETWEEN 29 AND 35 THEN '5_d29_35'
            WHEN f.days_late >= 36 THEN '6_d36_plus'
            ELSE 'z_unexpected'  -- must stay at 0 rows
        END AS bucket,
        COALESCE(d.order_delivered_customer_date < d.order_delivered_carrier_date, FALSE) AS flag_a,
        COALESCE(d.order_delivered_carrier_date < d.order_approved_at, FALSE) AS flag_b,
        COALESCE(
            f.due < f.order_approved_at OR f.due > f.order_approved_at + interval '46 days', FALSE
        ) AS odd_due
    FROM core.v_order_fact AS f
    INNER JOIN core.v_delivered AS d ON f.order_id = d.order_id
    WHERE f.days_late >= 22
),

-- rev = one clear score per reviewed order (lo = hi), as in query 3.
rev AS (
    SELECT
        r.order_id,
        MIN(r.review_score) AS lo,
        MAX(r.review_score) AS hi
    FROM core.reviews AS r
    INNER JOIN base AS b ON r.order_id = b.order_id
    GROUP BY r.order_id
),

sc AS (
    SELECT
        b.bucket,
        b.flag_a,
        b.flag_b,
        b.odd_due,
        b.flag_a OR b.flag_b OR b.odd_due AS any_odd,
        r.lo AS score
    FROM base AS b
    INNER JOIN rev AS r ON b.order_id = r.order_id
    WHERE r.lo = r.hi
)

-- k8_odd = mean score of the orders with any odd date; k8_clean = mean score of the others (the reading rule's number).
SELECT
    bucket,
    COUNT(*) AS n_scored,
    ROUND(AVG(score), 3) AS k8,
    COUNT(*) FILTER (WHERE flag_a) AS n_flag_a,
    COUNT(*) FILTER (WHERE flag_b) AS n_flag_b,
    COUNT(*) FILTER (WHERE odd_due) AS n_odd_due,
    COUNT(*) FILTER (WHERE any_odd) AS n_any_odd,
    ROUND(AVG(score) FILTER (WHERE any_odd), 3) AS k8_odd,
    ROUND(AVG(score) FILTER (WHERE NOT any_odd), 3) AS k8_clean
FROM sc
GROUP BY bucket
ORDER BY bucket;
