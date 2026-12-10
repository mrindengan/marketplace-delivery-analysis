-- Grain: input = the five SQL views that Power BI imports; output = one row per view (5 rows).
-- Expected: v_order_fact 99,441 (Orders, M-98), v_state 27 (State, M-96), v_order_category 97,268 (Order categories, sql/18),
--   v_category 74 (Category, M-109), v_seller 2,948 (Seller, M-111). Fails if any count differs.
--   Query 2: one row, the range the Date table must cover: 2016-09-01 to 2018-10-31, 791 days (M-100). Fails if it differs.
-- Read-only check for the Step 6 reconciliation (M-116): the row count of each imported view, compared in the README
--   with COUNTROWS of its Power BI table. The Date table is built in Power BI and gets a range check instead (M-90, M-100).
SELECT
    'Orders' AS pbi_table,
    'core.v_order_fact' AS sql_view,
    COUNT(*) AS n_rows
FROM core.v_order_fact
UNION ALL
SELECT
    'State',
    'core.v_state',
    COUNT(*)
FROM core.v_state
UNION ALL
SELECT
    'Order categories',
    'core.v_order_category',
    COUNT(*)
FROM core.v_order_category
UNION ALL
SELECT
    'Category',
    'core.v_category',
    COUNT(*)
FROM core.v_category
UNION ALL
SELECT
    'Seller',
    'core.v_seller',
    COUNT(*)
FROM core.v_seller;

-- Query 2: the Date table runs from the first day of the first purchase month to the last day of the last purchase
-- month, every order and any status (M-100), so its range and its number of days are compared with Power BI.
WITH r AS (
    SELECT
        DATE_TRUNC('month', MIN(purchase_date))::DATE AS first_day,
        (DATE_TRUNC('month', MAX(purchase_date)) + INTERVAL '1 month' - INTERVAL '1 day')::DATE AS last_day
    FROM core.v_order_fact
)

SELECT
    first_day,
    last_day,
    last_day - first_day + 1 AS n_days
FROM r;
