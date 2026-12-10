-- Grain: input = one row per delivered order (core.v_order_fact where is_delivered, 96,470 orders), repeated once per slice;
--   output = one row per slice: 'whole' (the whole period) and 'mar_2018' (purchased in March 2018); 2 rows.
-- Expected: whole = 96,470 orders, 6,534 late, 6.77%, 27 states with 16 red, 74 categories with 24 red, 780 multi-category
--   orders (sql/kpi_01, sql/17, sql/20, sql/18, M-140). mar_2018 = 1,328 late, 18.96%, 27 states with 19 red (M-140),
--   67 categories with at least 14 red, fewer than 780 multi-category orders. Fails if any value of the whole row differs.
-- Read-only test check for docs/pbi_test_table.md rows 5 and 7 (M-78, M-117): the red late-rate cells and the
--   multi-category note of page 2 under the Date slicer. "Red" copies the measure Above Overall: a state's or category's
--   late rate strictly above the late rate of all delivered orders in the same dates (Overall Late Rate).
WITH d AS (
    -- Each delivered order once per slice it belongs to: always 'whole', and 'mar_2018' if purchased in March 2018
    -- (the Date slicer filters on the purchase date).
    SELECT
        f.order_id,
        f.customer_state,
        f.is_late,
        s.slice
    FROM core.v_order_fact AS f
    CROSS JOIN
        LATERAL (
            VALUES
            ('whole', TRUE),
            ('mar_2018', f.purchase_date >= DATE '2018-03-01' AND f.purchase_date < DATE '2018-04-01')
        ) AS s (slice, keep)
    WHERE
        f.is_delivered
        AND s.keep
),

-- The late rate of each slice: the line a state or category must be above to be red (Overall Late Rate).
-- Not rounded, so a tie compares as in Power BI.
tot AS (
    SELECT
        slice,
        COUNT(*) AS n,
        COUNT(*) FILTER (WHERE is_late) AS n_late,
        COUNT(*) FILTER (WHERE is_late)::NUMERIC / COUNT(*) AS rate
    FROM d
    GROUP BY slice
),

-- One row per state and per category inside each slice, with its own late rate (an order counts in every
-- category it contains, D-23, as the category table does).
grp AS (
    SELECT
        slice,
        'state' AS kind,
        customer_state AS val,
        COUNT(*) FILTER (WHERE is_late)::NUMERIC / COUNT(*) AS rate
    FROM d
    GROUP BY slice, customer_state
    UNION ALL
    SELECT
        d.slice,
        'category' AS kind,
        c.category AS val,
        COUNT(*) FILTER (WHERE d.is_late)::NUMERIC / COUNT(*) AS rate
    FROM d
    INNER JOIN core.v_order_category AS c ON d.order_id = c.order_id
    GROUP BY d.slice, c.category
),

-- Orders in two or more categories inside each slice (the measure Multi Category Orders).
multi AS (
    SELECT
        d.slice,
        d.order_id
    FROM d
    INNER JOIN core.v_order_category AS c ON d.order_id = c.order_id
    GROUP BY d.slice, d.order_id
    HAVING COUNT(*) > 1
),

multi_n AS (
    SELECT
        slice,
        COUNT(*) AS n_multi
    FROM multi
    GROUP BY slice
)

-- One row per slice: compare with the Expected lines at the top.
SELECT
    t.slice,
    t.n,
    t.n_late,
    ROUND(100 * t.rate, 2) AS rate_pct,
    COUNT(*) FILTER (WHERE g.kind = 'state') AS n_state,
    COUNT(*) FILTER (WHERE g.kind = 'state' AND g.rate > t.rate) AS n_state_red,
    COUNT(*) FILTER (WHERE g.kind = 'category') AS n_cat,
    COUNT(*) FILTER (WHERE g.kind = 'category' AND g.rate > t.rate) AS n_cat_red,
    COALESCE(m.n_multi, 0) AS n_multi
FROM tot AS t
INNER JOIN grp AS g ON t.slice = g.slice
LEFT JOIN multi_n AS m ON t.slice = m.slice
GROUP BY t.slice, t.n, t.n_late, t.rate, m.n_multi
ORDER BY t.slice;
