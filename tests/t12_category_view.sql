-- Grain: input = core.v_category (one row per category) and the bridge core.v_order_category; output = one row of totals, only when a total is not the recorded one (0 rows = pass).
-- Expected: 0 rows. Recorded (sql/44, run 8 Dec 2026; M-109): 74 rows, 74 distinct categories, 0 empty;
--   0 bridge categories missing from the list; 0 listed categories without a delivered order.
--   74 distinct reader labels in category_label (run 9 Dec 2026; M-137 (e)).
-- Fails if: a row comes back; it shows the actual totals.
-- used: the categories that appear in the bridge (delivered orders only).
WITH used AS (
    SELECT DISTINCT category
    FROM core.v_order_category
),

-- the list on its own
list_totals AS (
    SELECT
        COUNT(*) AS n_rows,
        COUNT(DISTINCT category) AS n_distinct,
        COUNT(*) FILTER (WHERE category IS NULL) AS n_empty,
        COUNT(DISTINCT category_label) AS n_label_distinct
    FROM core.v_category
),

-- bridge categories that the list lacks
missing AS (
    SELECT COUNT(*) AS n_missing
    FROM (
        SELECT category FROM used
        EXCEPT
        SELECT category FROM core.v_category
    ) AS a
),

-- listed categories with no delivered order
unused AS (
    SELECT COUNT(*) AS n_unused
    FROM (
        SELECT category FROM core.v_category
        EXCEPT
        SELECT category FROM used
    ) AS b
)

-- each CTE has one row, so the CROSS JOINs give one row of all totals
SELECT *
FROM list_totals
CROSS JOIN missing
CROSS JOIN unused
WHERE
    n_rows <> 74
    OR n_distinct <> 74
    OR n_empty <> 0
    OR n_label_distinct <> 74
    OR n_missing <> 0
    OR n_unused <> 0;
