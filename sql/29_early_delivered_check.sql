-- Grain: input = one row per delivered order that reached the customer before its carrier hand-over (CTE e) and one row per seller with their one-seller orders (CTE b); output = one row of four counts.
-- Expected: n_odd 23 (D-12), n_one_seller 4, n_late 0, n_late_ranked 0 (run 6 Nov 2026, M-46). Any other number is a fail. n_late and n_late_ranked at 0 mean the 23 orders cannot change the seller scoreboard.
-- e: the date conflict of D-12 (pair a): delivered orders whose delivery date is before the carrier hand-over date.
WITH e AS (
    SELECT  order_id,
            is_late
    FROM    core.v_delivered
    WHERE   order_delivered_customer_date < order_delivered_carrier_date
),
-- b: delivered orders per seller, counting one-seller orders only; n_orders >= 30 below is the ranked-seller rule (D-09, D-27).
b AS (
    SELECT  seller_id,
            COUNT(*) AS n_orders
    FROM    core.v_one_seller
    GROUP BY seller_id
)
-- n_odd: all 23. n_one_seller: those that have exactly one seller. n_late: of those, the late ones. n_late_ranked: late ones whose seller has 30 or more orders.
SELECT  COUNT(*) AS n_odd,
        COUNT(*) FILTER (WHERE o.order_id IS NOT NULL) AS n_one_seller,
        COUNT(*) FILTER (WHERE o.order_id IS NOT NULL AND e.is_late) AS n_late,
        COUNT(*) FILTER (WHERE e.is_late AND b.n_orders >= 30) AS n_late_ranked
FROM e
LEFT JOIN core.v_one_seller AS o ON o.order_id = e.order_id
LEFT JOIN b ON b.seller_id = o.seller_id;