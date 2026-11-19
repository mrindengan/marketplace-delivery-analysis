-- Grain: input = one row per delivered one-seller order, from the view and from the old rule written out in full; output = one row per order that is in only one of them (0 rows = pass).
-- Expected: 0 rows. core.v_one_seller equals the old definition of sql/kpi_03 and sql/22 (M-41, M-59). EXCEPT treats two NULLs as equal, so the one order with no carrier date is compared correctly.
-- Fails if: any row comes back; 'in_view_not_old' means the view holds a row the old rule does not, 'in_old_not_view' the reverse. The columns are matched by position.
-- AI-drafted from M-65 at my request (query written by Claude; I read it and ran it).
WITH old_def AS (
    -- The one-seller rule written out in full, as sql/28 check 3 has it.
    SELECT
        o.order_id,
        MIN(i.seller_id) AS seller_id,
        BOOL_OR(o.order_delivered_customer_date::date > o.order_estimated_delivery_date::date) AS is_late,
        MIN(i.shipping_limit_date) AS due,
        MAX(o.order_delivered_carrier_date) AS handed_at,
        MAX(o.order_approved_at) AS approved_at
    FROM core.orders AS o
    JOIN core.order_items AS i ON i.order_id = o.order_id
    WHERE
        o.order_status = 'delivered'
        AND o.order_delivered_customer_date IS NOT NULL
    GROUP BY o.order_id
    HAVING COUNT(DISTINCT i.seller_id) = 1
),

new_def AS (
    SELECT
        order_id,
        seller_id,
        is_late,
        due,
        order_delivered_carrier_date,
        order_approved_at
    FROM core.v_one_seller
)

-- EXCEPT in both directions.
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
