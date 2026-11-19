-- Grain: input = one row per delivered order, from the view and from the old rule written out in full; output = one row per order that is in only one of them (0 rows = pass).
-- Expected: 0 rows. The two sets are equal, so core.v_delivered says what the old base of sql/kpi_01 said (M-41, M-59).
-- Fails if: any row comes back; 'in_view_not_old' means the view holds an order the old rule does not, 'in_old_not_view' the reverse.
-- AI-drafted from M-65 at my request (query written by Claude; I read it and ran it).
WITH old_def AS (
    -- The delivered rule written out in full, as sql/28 check 2 has it.
    SELECT
        order_id,
        order_delivered_customer_date::date > order_estimated_delivery_date::date AS is_late
    FROM core.orders
    WHERE
        order_status = 'delivered'
        AND order_delivered_customer_date IS NOT NULL
),

new_def AS (
    SELECT
        order_id,
        is_late
    FROM core.v_delivered
)

-- EXCEPT in both directions: equal counts alone can hide different rows.
SELECT
    'in_view_not_old' AS problem,
    a.*
FROM (
    SELECT * FROM new_def
    EXCEPT
    SELECT * FROM old_def
) AS a
UNION ALL
SELECT
    'in_old_not_view',
    b.* -- noqa: AM04
FROM (
    SELECT * FROM old_def
    EXCEPT
    SELECT * FROM new_def
) AS b;
