-- Grain: input = delivered one-seller orders per ranked seller (core.v_one_seller, at least 30, D-09), delivered orders per
--   customer state (core.v_order_fact) and delivered order-category pairs per category (core.v_order_category, D-23);
--   output = one row per lever (3 rows).
-- Expected: Sellers 615 groups, 307 above the median 0.0556, 1,704.94 late orders removed; Product categories 74, 37,
--   0.0612, 770.69; Customer states 27, 13, 0.0960, 631.68 (sql/51 query 2, M-159); 0 rows labelled z_unexpected.
--   Fails if any differs. Test: tests/t14_lever_order_view.sql.
-- Source of the Power BI lever table on page 3 (M-162). The D-34 rule exactly as in sql/51 query 2 (the same g, gr and gm):
--   the late orders that go away if every group above its lever's median group late rate came down to it. The levers
--   overlap (one late order can sit under a seller, a state and a category), so the three numbers do not add up (D-01).
--   Scenario numbers only: no order or late-order counts, which Power BI counts with its measures (M-111).
CREATE OR REPLACE VIEW core.v_lever_order AS
-- g = one row per group of each lever: the lever's key, the group, its orders and its late orders.
--   Sellers: ranked only (D-09); states and categories: all, small ones included (D-21); categories count an order
--   once per category (D-23).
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

-- One row per lever. No ORDER BY: a view keeps no order, the visual sorts.
SELECT
    -- The label the reader sees; z_unexpected must never appear.
    CASE g.lever
        WHEN 'seller' THEN 'Sellers'
        WHEN 'category' THEN 'Product categories'
        WHEN 'state' THEN 'Customer states'
        ELSE 'z_unexpected'
    END AS lever,
    COUNT(*) AS n_groups,
    COUNT(*) FILTER (WHERE g.rate > gm.med) AS n_above,
    -- The median as a fraction (0.0556 = 5.56%); Power BI formats it as a percent.
    ROUND(MAX(gm.med), 4) AS median_late_rate,
    -- GREATEST(0, ...) leaves a group at or under the median at 0.
    ROUND(SUM(GREATEST(0, g.n_late - gm.med * g.n)), 2) AS late_orders_removed
FROM gr AS g
INNER JOIN gm ON g.lever = gm.lever
GROUP BY g.lever;
