-- Grain: one row per category: the 73 English labels of core.category_translation (M-35, D-10) and 'Uncategorised' (D-14).
--   Two columns: category (the name the bridge and the Power BI relationship use) and category_label (reader text, M-137 (e)).
-- Expected: Check 1: 74 rows, 74 distinct, 0 empty, 74 distinct labels. Check 2: 0 and 0 (every bridge category is in the list, and every listed category
--   has at least one delivered order). Any other number is a fail.
-- Source of the Power BI table `Category`, above the bridge `Order categories` (M-109); descriptions only, no counts (M-111).
-- Reads the translation table, not the bridge, so Check 2 can fail.
CREATE OR REPLACE VIEW core.v_category AS
WITH names AS (
    SELECT product_category_name_english AS category
    FROM core.category_translation
    -- UNION ALL, not UNION: a duplicate label stays visible in Check 1 instead of being merged. The column name comes from the first SELECT.
    UNION ALL
    SELECT 'Uncategorised'
)

SELECT
    category,
    -- Reader text (M-137 (e)): underscores to spaces, first letter capital ("bed_bath_table" becomes "Bed bath table").
    -- Last column, because a replaced view matches columns by position (M-98).
    UPPER(LEFT(category, 1)) || SUBSTR(REPLACE(category, '_', ' '), 2) AS category_label
FROM names;

-- Check 1: the list on its own. n_distinct below n_rows means a duplicate name; n_empty must be 0;
-- n_label_distinct below n_rows means two names became the same reader label (M-137 (e)).
SELECT
    COUNT(*) AS n_rows,
    COUNT(DISTINCT category) AS n_distinct,
    COUNT(*) FILTER (WHERE category IS NULL) AS n_empty,
    COUNT(DISTINCT category_label) AS n_label_distinct
FROM core.v_category;

-- Check 2: the list against the bridge, both ways (EXCEPT). Fails on any count above 0.
-- used: the categories that appear in core.v_order_category (delivered orders only).
WITH used AS (
    SELECT DISTINCT category
    FROM core.v_order_category
)

SELECT
    'in_bridge_not_list' AS direction,
    COUNT(*) AS n_rows
FROM (
    SELECT category FROM used
    EXCEPT
    SELECT category FROM core.v_category
) AS a
UNION ALL
SELECT
    'in_list_not_bridge',
    COUNT(*)
FROM (
    SELECT category FROM core.v_category
    EXCEPT
    SELECT category FROM used
) AS b;
