-- Grain: input = delivered one-seller orders per ranked seller (core.v_one_seller, at least 30, D-09), delivered orders per
--   customer state (core.v_order_fact) and delivered order-category pairs per category (core.v_order_category, D-23);
--   output = one row per lever and benchmark (3 levers x 2 benchmarks = 6 rows).
-- Expected: the median rows equal sql/51 query 2 and core.v_lever_order (M-159): Sellers 615 groups, 307 above 0.0556,
--   1,704.94 removed; Product categories 74, 37, 0.0612, 770.69; Customer states 27, 13, 0.0960, 631.68. The seller
--   top-quartile rate is 0.0323 (D-30, sql/50 query 1). bench_rate equals pc_check on every row (the exact numeric
--   interpolation equals PERCENTILE_CONT). 0 rows labelled z_unexpected. Fails if any differs.
--   The top-quartile removals are the result of the check (M-164); they are not known before the run.
-- Read-only Numbers-first check of the D-34 lever rule with a second benchmark (M-164, option R2). Pass rule, fixed in
--   M-164 before the run: sellers-first holds if the seller lever is still the largest of the three under the top
--   quartile; if only categories and states swap places, sellers-first holds and the second and third places depend on
--   the benchmark; if sellers are not first, the recommendation goes back to the gate.

-- g = one row per group of each lever, exactly as in sql/52 (the same groups as D-34).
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

-- gm = each lever's median group late rate, exactly as in sql/52 (the middle row, or the mean of the two middle rows).
gm AS (
    SELECT
        lever,
        AVG(rate) AS med
    FROM gr
    WHERE rn IN ((cnt + 1) / 2, (cnt + 2) / 2)
    GROUP BY lever
),

-- qp = where the 25th percentile sits in each lever's list, as PERCENTILE_CONT places it: position 1 + 0.25 x (cnt - 1),
--   between rows FLOOR and CEIL of that position. pc_check is PERCENTILE_CONT itself (a double), kept only to compare.
qp AS (
    SELECT
        lever,
        1 + 0.25 * (MAX(cnt) - 1) AS pos,
        PERCENTILE_CONT(0.25) WITHIN GROUP (ORDER BY rate) AS pc_check
    FROM gr
    GROUP BY lever
),

-- gq = each lever's top-quartile rate in exact numeric: the lower row's rate plus the fraction of the step to the next
--   row (the same interpolation as PERCENTILE_CONT, without the double-precision copy of M-157).
gq AS (
    SELECT
        q.lever,
        q.pc_check,
        MAX(r.rate) FILTER (WHERE r.rn = FLOOR(q.pos))
        + (q.pos - FLOOR(q.pos))
        * (MAX(r.rate) FILTER (WHERE r.rn = CEIL(q.pos)) - MAX(r.rate) FILTER (WHERE r.rn = FLOOR(q.pos))) AS q1
    FROM qp AS q
    INNER JOIN gr AS r ON q.lever = r.lever
    GROUP BY q.lever, q.pos, q.pc_check
),

-- bm = the two benchmarks per lever, one row each: the D-34 median and the M-164 top quartile.
bm AS (
    SELECT
        lever,
        'a_median' AS benchmark,
        med AS bench,
        med::double precision AS pc_check
    FROM gm
    UNION ALL
    SELECT
        lever,
        'b_top_quartile' AS benchmark,
        q1 AS bench,
        pc_check
    FROM gq
),

-- lv = the D-34 rule under each benchmark: every group above the benchmark brought down to it.
lv AS (
    SELECT
        b.benchmark,
        -- The label the reader sees; z_unexpected must never appear.
        CASE g.lever
            WHEN 'seller' THEN 'Sellers'
            WHEN 'category' THEN 'Product categories'
            WHEN 'state' THEN 'Customer states'
            ELSE 'z_unexpected'
        END AS lever,
        COUNT(*) AS n_groups,
        COUNT(*) FILTER (WHERE g.rate > b.bench) AS n_above,
        ROUND(MAX(b.bench), 4) AS bench_rate,
        ROUND(MAX(b.pc_check)::numeric, 4) AS pc_check,
        -- GREATEST(0, ...) leaves a group at or under the benchmark at 0.
        ROUND(SUM(GREATEST(0, g.n_late - b.bench * g.n)), 2) AS late_orders_removed
    FROM gr AS g
    INNER JOIN bm AS b ON g.lever = b.lever
    GROUP BY b.benchmark, g.lever
)

-- One row per lever and benchmark; lever_place 1 = the largest lever under that benchmark (RANK: a tie shares a place).
SELECT
    benchmark,
    lever,
    n_groups,
    n_above,
    bench_rate,
    pc_check,
    late_orders_removed,
    RANK() OVER (PARTITION BY benchmark ORDER BY late_orders_removed DESC) AS lever_place
FROM lv
ORDER BY benchmark, lever_place;
