-- Grain: input = one row per order in core.orders, with its item and payment row counts; output = one row of counts, only when a count is not the recorded one (0 rows = pass).
-- Expected: 0 rows. Recorded: 99,441 orders; 775 without items, none of them delivered; 1 without a payment row (M-25); 2,961 with several payment rows; 9,803 with several item rows (M-57).
-- Fails if: a row comes back; it shows the actual counts.
-- AI-drafted from M-65 at my request (query written by Claude; I read it and ran it).
WITH o AS (
    SELECT  order_id,
            order_status
    FROM core.orders
),
ic AS (
    SELECT  order_id,
            COUNT(*) AS n_items
    FROM core.order_items
    GROUP BY order_id
),
pc AS (
    SELECT  order_id,
            COUNT(*) AS n_pay
    FROM core.payments
    GROUP BY order_id
),
x AS (
    -- One row per order; an order with no item or payment row gets 0 (LEFT JOIN).
    SELECT  o.order_id,
            o.order_status,
            COALESCE(ic.n_items, 0) AS n_items,
            COALESCE(pc.n_pay, 0) AS n_pay
    FROM o
    LEFT JOIN ic ON ic.order_id = o.order_id
    LEFT JOIN pc ON pc.order_id = o.order_id
),
totals AS (
    SELECT  COUNT(*) AS n_orders,
            COUNT(*) FILTER (WHERE n_items = 0) AS n_no_items,
            COUNT(*) FILTER (WHERE n_items = 0 AND order_status = 'delivered') AS n_no_items_delivered,
            COUNT(*) FILTER (WHERE n_pay = 0) AS n_no_pay,
            COUNT(*) FILTER (WHERE n_pay > 1) AS n_several_pay,
            COUNT(*) FILTER (WHERE n_items > 1) AS n_several_items
    FROM x
)
SELECT  *
FROM totals
WHERE n_orders <> 99441
    OR n_no_items <> 775
    OR n_no_items_delivered <> 0
    OR n_no_pay <> 1
    OR n_several_pay <> 2961
    OR n_several_items <> 9803;
