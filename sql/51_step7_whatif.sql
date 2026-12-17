-- Grain: Part A input = one row per delivered one-seller order (core.v_one_seller), grouped to one row per ranked
--   seller (615, at least 30 orders, D-09) and narrowed to the top 33 (D-31); Part B input = one row per delivered order
--   (core.v_delivered) with its reviews collapsed to one row per order; output = one row (Parts A and B side by side).
-- Expected: n_top 33 and top_late 2,047 (31.33% of 6,534, sql/50 query 4, M-51); n_below 5 (M-155);
--   rate_now_pct 6.77 (6,534 late of 96,470 delivered, sql/kpi_01); k9_now_pct 12.77 (sql/35); gap_g1_pts 53.19 and
--   gap_g2_pts 15.84 (sql/50 query 2: 25.0768 - 9.2319; 15.85 from the rounded 25.08 - 9.23). Fails if any differs.
--   New, no expected value (first run 2026-12-16): saved 692.4, rate_after_pct 6.06, own_share_pct 17.9;
--   moved 674.81, fall_g1_pts 0.38, fall_g2_pts 0.11.
--   Inputs for the spreadsheet tab (docs/step7_whatif.xlsx, M-160, M-161): n_delivered 96,470 and n_late 6,534
--   (sql/kpi_01); n_late_scored 6,368 and n_scored 95,635 (6,368 late + 89,267 on time; sql/50 query 2, D-33, M-158).
--   Fails if any differs.
-- Step 7 what-if (plan line 44). Part A: if the top 33 late-contributing sellers reached the median seller late rate,
--   how far would the overall late rate fall? Part B: by how many percentage points would the share of 1-2 star reviews
--   (K9) fall if the observed review gap held? Association-based, not causal (D-03).
--   Records: D-29 to D-33, M-154, M-155, M-157, M-158.
-- Query 2 (Part C, the lever order on page 3, D-34): Grain: input = delivered one-seller orders per ranked seller,
--   delivered orders per customer state, and delivered order-category pairs per category (D-23); output = one row per
--   lever (3 rows). Expected: seller 615 groups, 79,176 orders, 5,436 late, median 5.56% (D-30); state 27, 96,470,
--   6,534; category 74, 97,268, 6,551 (M-76, sql/39). Fails if any differs. New (first run 2026-12-16): saved
--   1,704.94 (seller), 770.69 (category), 631.68 (state); medians 6.12% (category) and 9.60% (state); M-159.

-- s = one row per ranked seller: delivered one-seller orders, late orders (K5, D-07),
--   and the seller's own late orders: handed to the carrier after the deadline day (D-24, calendar day).
WITH s AS (
    SELECT
        seller_id,
        COUNT(*) AS n_orders,
        COUNT(*) FILTER (WHERE is_late) AS n_late,
        COUNT(*) FILTER (WHERE is_late AND order_delivered_carrier_date::date > due::date) AS n_own
    FROM core.v_one_seller
    GROUP BY seller_id
    -- HAVING filters after GROUP BY: only sellers with at least 30 orders are ranked (D-09).
    HAVING COUNT(*) >= 30
),

-- m = the target: the median of the 615 sellers' late rates, each seller counted once (D-30: 5.56%).
--   PERCENTILE_DISC returns the rate of a real seller at full precision; with 615 sellers (an odd count) it is the same
--   308th rate PERCENTILE_CONT gives, without the double-precision copy that counted the median seller as below it.
m AS (
    SELECT PERCENTILE_DISC(0.5) WITHIN GROUP (ORDER BY n_late::numeric / n_orders) AS med
    FROM s
),

-- t = the top 33 sellers (more than 29 late orders, D-31, M-50) with the late orders each would lose at the target.
t AS (
    SELECT
        s.n_late,
        s.n_own,
        -- below = already under the target (M-155: counted, not raised).
        s.n_late::numeric / s.n_orders < m.med AS below,
        -- GREATEST(0, ...) never raises a seller already under the target, so it saves 0 (M-155).
        GREATEST(0, s.n_late - m.med * s.n_orders) AS saved
    FROM s
    -- m has one row, so the CROSS JOIN only puts the target beside every seller.
    CROSS JOIN m
    WHERE s.n_late > 29
),

-- a = all delivered orders and all late orders: the base of the overall late rate (K2, D-08).
a AS (
    SELECT
        COUNT(*) AS n_all,
        COUNT(*) FILTER (WHERE is_late) AS n_late_all
    FROM core.v_delivered
),

-- pa = Part A as one row; Part B reads saved from it.
pa AS (
    -- One row: the top 33 and their late orders, the count already under the target, the late orders removed,
    --   the late rate now and after, and the share of the top 33's late orders that were their own (Y of D-29, M-154).
    SELECT
        COUNT(*) AS n_top,
        SUM(t.n_late) AS top_late,
        COUNT(*) FILTER (WHERE t.below) AS n_below,
        ROUND(SUM(t.saved), 1) AS saved,
        ROUND(100.0 * MAX(a.n_late_all) / MAX(a.n_all), 2) AS rate_now_pct,
        ROUND(100.0 * (MAX(a.n_late_all) - SUM(t.saved)) / MAX(a.n_all), 2) AS rate_after_pct,
        ROUND(100.0 * SUM(t.n_own) / SUM(t.n_late), 1) AS own_share_pct
    FROM t
    -- a has one row, so the CROSS JOIN only puts the two totals beside the top 33.
    CROSS JOIN a
),

-- Part B: the review effect (D-32 K9, D-33 gaps, M-158 scored share).
-- o = every delivered order (96,470): its late flag (D-07) and its delivery day.
o AS (
    SELECT
        order_id,
        is_late,
        order_delivered_customer_date::date AS delivered_day
    FROM core.v_delivered
),

-- rev = one row per reviewed delivered order: lowest and highest score (lo = hi is one clear score, M-05, M-06)
--   and any_early = a review created on a day before the delivery day (D-13, as in sql/kpi_05 and sql/50).
rev AS (
    SELECT
        rw.order_id,
        MIN(rw.review_score) AS lo,
        MAX(rw.review_score) AS hi,
        BOOL_OR(rw.review_creation_date::date < o.delivered_day) AS any_early
    FROM core.reviews AS rw
    INNER JOIN o ON rw.order_id = o.order_id
    GROUP BY rw.order_id
),

-- rv = one row of review counts over all delivered orders. The LEFT JOIN keeps orders with no review (r.lo is NULL),
--   so n_late counts all 6,534 late orders while the scored counts need one clear score.
--   k9_late, k9_on and k9_after are K9 in percent for late, on-time and late reviewed after arrival (D-33).
rv AS (
    SELECT
        -- n_delivered = every delivered order, reviewed or not (the base of the late rate, K2).
        COUNT(*) AS n_delivered,
        COUNT(*) FILTER (WHERE o.is_late) AS n_late,
        COUNT(*) FILTER (WHERE o.is_late AND r.lo = r.hi) AS n_late_scored,
        COUNT(*) FILTER (WHERE r.lo = r.hi) AS n_scored,
        COUNT(*) FILTER (WHERE r.lo = r.hi AND r.lo <= 2) AS n_bad,
        100.0 * COUNT(*) FILTER (WHERE o.is_late AND r.lo = r.hi AND r.lo <= 2)
        / COUNT(*) FILTER (WHERE o.is_late AND r.lo = r.hi) AS k9_late,
        100.0 * COUNT(*) FILTER (WHERE NOT o.is_late AND r.lo = r.hi AND r.lo <= 2)
        / COUNT(*) FILTER (WHERE NOT o.is_late AND r.lo = r.hi) AS k9_on,
        100.0 * COUNT(*) FILTER (WHERE o.is_late AND NOT r.any_early AND r.lo = r.hi AND r.lo <= 2)
        / COUNT(*) FILTER (WHERE o.is_late AND NOT r.any_early AND r.lo = r.hi) AS k9_after
    FROM o
    LEFT JOIN rev AS r ON o.order_id = r.order_id
),

-- e = Part A and the review counts in one row, plus moved: the removed late orders that carry a score,
--   saved times the share of late orders with one (6,368 of 6,534, M-158). pa.saved is already rounded to 0.1.
e AS (
    SELECT
        pa.*,
        rv.*,
        pa.saved * rv.n_late_scored / rv.n_late AS moved
    FROM rv
    CROSS JOIN pa
)

-- One row: Part A's seven numbers, then K9 now, the scored orders moved, the two gaps in percentage points
--   (G1 all late against on time, G2 late reviewed after arrival against on time, D-33), and the fall of K9 in
--   percentage points under each gap: moved orders swap a late K9 for an on-time K9, spread over all scored orders.
SELECT
    n_top,
    top_late,
    n_below,
    saved,
    rate_now_pct,
    rate_after_pct,
    own_share_pct,
    ROUND(100.0 * n_bad / n_scored, 2) AS k9_now_pct,
    ROUND(moved, 2) AS moved,
    ROUND(k9_late - k9_on, 2) AS gap_g1_pts,
    ROUND(k9_after - k9_on, 2) AS gap_g2_pts,
    ROUND(moved * (k9_late - k9_on) / n_scored, 2) AS fall_g1_pts,
    ROUND(moved * (k9_after - k9_on) / n_scored, 2) AS fall_g2_pts,
    -- Inputs for the spreadsheet tab (M-160, M-161): the four counts its arithmetic needs.
    n_delivered,
    n_late,
    n_late_scored,
    n_scored
FROM e;

-- Part C: one rule for all three levers (D-34): the late orders that go away if every group above its lever's
--   median group late rate came down to it. The levers overlap (one late order can sit under a seller, a state and
--   a category), so the three numbers do not add up (D-01, D-34).
-- g = one row per group of each lever: the lever's name, the group, its orders and its late orders.
--   UNION ALL stacks the levers, so the same rows below size them all. Sellers: ranked only (D-09);
--   states and categories: all, small ones included (D-21, D-34); categories count an order once per category (D-23).
WITH g AS (
    SELECT
        'seller' AS lever,
        seller_id AS grp,
        COUNT(*) AS n,
        COUNT(*) FILTER (WHERE is_late) AS n_late
    FROM core.v_one_seller
    GROUP BY seller_id
    HAVING COUNT(*) >= 30
    UNION ALL
    SELECT
        'state' AS lever,
        customer_state AS grp,
        COUNT(*) AS n,
        COUNT(*) FILTER (WHERE is_late) AS n_late
    FROM core.v_order_fact
    WHERE is_delivered
    GROUP BY customer_state
    UNION ALL
    SELECT
        'category' AS lever,
        c.category AS grp,
        COUNT(*) AS n,
        COUNT(*) FILTER (WHERE d.is_late) AS n_late
    FROM core.v_order_category AS c
    INNER JOIN core.v_delivered AS d ON d.order_id = c.order_id
    GROUP BY c.category
),

-- gr = every group with its late rate, its place in its lever's list (rn, lowest rate first) and the list length.
gr AS (
    SELECT
        lever,
        n,
        n_late,
        n_late::numeric / n AS rate,
        ROW_NUMBER() OVER (PARTITION BY lever ORDER BY n_late::numeric / n) AS rn,
        COUNT(*) OVER (PARTITION BY lever) AS cnt
    FROM g
),

-- gm = each lever's median group late rate, exact: the middle row, or the mean of the two middle rows.
--   AVG only ever sees those one or two middle rows, so it returns the median, not the mean of all rates
--   (for an even count the median is defined as the mean of the two middle values, as PERCENTILE_CONT gives).
--   Integer division: 27 groups give rows 14 and 14; 74 groups give rows 37 and 38.
--   The exact numeric median avoids the double-precision copy that counted a group at the median as above it (M-157).
gm AS (
    SELECT
        lever,
        AVG(rate) AS med
    FROM gr
    WHERE rn IN ((cnt + 1) / 2, (cnt + 2) / 2)
    GROUP BY lever
)

-- One row per lever, biggest first: groups, orders, late orders, the median, the groups above it,
--   and saved = the late orders that go away (GREATEST(0, ...) leaves a group at or under the median at 0).
SELECT
    g.lever,
    COUNT(*) AS n_groups,
    SUM(g.n) AS n_orders,
    SUM(g.n_late) AS n_late,
    ROUND(100 * MAX(gm.med), 2) AS med_pct,
    COUNT(*) FILTER (WHERE g.rate > gm.med) AS n_above,
    ROUND(SUM(GREATEST(0, g.n_late - gm.med * g.n)), 2) AS saved
FROM gr AS g
INNER JOIN gm ON g.lever = gm.lever
GROUP BY g.lever
ORDER BY saved DESC;
