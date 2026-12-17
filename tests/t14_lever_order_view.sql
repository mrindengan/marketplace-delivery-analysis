-- Grain: input = core.v_lever_order (one row per lever, 3 rows) and the 3 rows recorded in M-159 (sql/51 query 2,
--   run 16 Dec 2026); output = one row per row that is in one and not the other (0 rows = pass).
-- Expected: 0 rows. Recorded: Sellers 615 / 307 / 0.0556 / 1704.94; Product categories 74 / 37 / 0.0612 / 770.69;
--   Customer states 27 / 13 / 0.0960 / 631.68 (M-159, M-162).
-- Fails if: a row comes back; it shows which side holds it (a wrong value shows up once on each side).
-- expected = the recorded rows of M-159
WITH expected AS (
    SELECT
        e.lever,
        e.n_groups,
        e.n_above,
        e.median_late_rate,
        e.late_orders_removed
    FROM (
        VALUES
        ('Sellers', 615, 307, 0.0556, 1704.94),
        ('Product categories', 74, 37, 0.0612, 770.69),
        ('Customer states', 27, 13, 0.0960, 631.68)
    ) AS e (lever, n_groups, n_above, median_late_rate, late_orders_removed)
),

-- actual = the view Power BI imports
actual AS (
    SELECT
        lever,
        n_groups,
        n_above,
        median_late_rate,
        late_orders_removed
    FROM core.v_lever_order
)

-- EXCEPT both ways: rows in the view and not recorded, then rows recorded and not in the view
SELECT
    'in_view_not_recorded' AS direction,
    a.lever,
    a.n_groups,
    a.n_above,
    a.median_late_rate,
    a.late_orders_removed
FROM (
    SELECT
        lever,
        n_groups,
        n_above,
        median_late_rate,
        late_orders_removed
    FROM actual
    EXCEPT
    SELECT
        lever,
        n_groups,
        n_above,
        median_late_rate,
        late_orders_removed
    FROM expected
) AS a
UNION ALL
SELECT
    'in_recorded_not_view' AS direction,
    b.lever,
    b.n_groups,
    b.n_above,
    b.median_late_rate,
    b.late_orders_removed
FROM (
    SELECT
        lever,
        n_groups,
        n_above,
        median_late_rate,
        late_orders_removed
    FROM expected
    EXCEPT
    SELECT
        lever,
        n_groups,
        n_above,
        median_late_rate,
        late_orders_removed
    FROM actual
) AS b;
