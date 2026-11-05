-- Grain: input = one row per order item; output = the sellers in places 1 to 10 (10 rows, more when a tie sits at place 10), each carrying the check totals.
-- Expected: 615 ranked sellers, about 79,200 orders (83.2% of 95,195) and about 5,430 late (83.3% of 6,521). Fails if a gap above about 1%, which means checking the base. Rows: 10, or more when a tie sits at place 10 (M-43).
-- AI line: the RANK comment, the RANK sort and the final ORDER BY are AI-drafted from M-43 (5 Nov 2026); layout from the task card (Claude's example on different data, names filled in by me)
WITH p AS (
    SELECT  o.order_id,
            MIN(i.seller_id) AS seller_id,
            BOOL_OR(o.order_delivered_customer_date::date > o.order_estimated_delivery_date::date) AS is_late
    FROM core.orders AS o
    JOIN core.order_items AS i ON i.order_id = o.order_id
    WHERE o.order_status = 'delivered'
        AND o.order_delivered_customer_date IS NOT NULL
    GROUP BY o.order_id
    HAVING COUNT(DISTINCT i.seller_id) = 1
),
s AS (
    SELECT  seller_id,
        COUNT(*) AS n_orders,
        COUNT(*) FILTER (WHERE is_late) AS n_late
    FROM p
    GROUP BY seller_id
),
r AS (
    SELECT  seller_id,
            n_orders,
            n_late,
            ROUND(100.0 * n_late / n_orders, 3) AS late_pct,
            -- RANK on the exact ratio, then orders; no seller_id here, so equal rate and equal orders share a place (M-43, replaces M-42(b)).
            -- tie_size = 2 at place 10 (min 30) showed such a tie, so the list can show 11 names; seller_id is only used to print in order.
            RANK() OVER (ORDER BY n_late::numeric / n_orders DESC, n_orders DESC) AS pos
    FROM s
    WHERE n_orders >= 30
),
t AS (
    SELECT  r.*,
        COUNT(*) OVER () AS n_ranked,
        SUM(n_orders) OVER () AS total_orders,
        SUM(n_late) OVER () AS total_late,
        COUNT(*) OVER (PARTITION BY n_late, n_orders) AS tie_size
    FROM r
)
SELECT *
FROM t
WHERE pos <= 10
ORDER BY pos, seller_id;