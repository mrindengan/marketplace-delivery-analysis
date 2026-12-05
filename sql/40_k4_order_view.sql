-- Grain: one row per order, all 99,441 orders in any status (core.orders), with the purchase date, the customer state and the K4 overdue flag.
-- Expected: 99,441 rows and 99,441 distinct orders, 2,961 overdue, 0 without a state (run 3 Dec 2026, M-94);
--   per purchase month it matches sql/kpi_02 (25 rows, 0 rows both ways with EXCEPT). Any other number is a fail.
-- Source of the K4 visuals in Power BI (M-89). The overdue rule and the snapshot are those of sql/kpi_02 (K4, M-54).
-- The late flag of delivered orders stays on core.v_model_orders (M-84); overdue and late are different groups.
-- Not imported into Power BI; read by core.v_order_fact (M-97).
CREATE OR REPLACE VIEW core.v_k4_orders AS
-- snap: the K4 snapshot, the latest of the four event columns (2018-10-17 17:30:18, set by the purchase column; M-54).
WITH snap AS (
    SELECT
        GREATEST(
            MAX(order_purchase_timestamp),
            MAX(order_approved_at),
            MAX(order_delivered_carrier_date),
            MAX(order_delivered_customer_date)
        ) AS cut_off
    FROM core.orders
)

-- One row per order. Overdue = no delivered date and a promised date before the snapshot (K4); the flag says nothing about the cause.
SELECT
    o.order_id,
    o.order_purchase_timestamp::date AS purchase_date,
    c.customer_state,
    (
        o.order_delivered_customer_date IS NULL
        AND o.order_estimated_delivery_date < s.cut_off
    ) AS is_overdue
FROM core.orders AS o
-- LEFT JOIN, so no order is lost if it has no customer row (n_no_state in Check 1 must be 0)
LEFT JOIN core.customers AS c ON c.customer_id = o.customer_id
CROSS JOIN snap AS s;

-- Check 1: the view on its own. Fails on any number other than the Expected line (n_orders below n means duplicates).
SELECT
    COUNT(*) AS n,
    COUNT(DISTINCT order_id) AS n_orders,
    COUNT(*) FILTER (WHERE is_overdue) AS n_overdue,
    COUNT(*) FILTER (WHERE customer_state IS NULL) AS n_no_state
FROM core.v_k4_orders;

-- Check 2: the view against sql/kpi_02, compared both ways. Fails on any other number than 0, 0, 25, 25.
-- v: the monthly numbers from the view.
WITH v AS (
    SELECT
        DATE_TRUNC('month', purchase_date)::date AS month,
        COUNT(*) AS total,
        COUNT(*) FILTER (WHERE is_overdue) AS overdue
    FROM core.v_k4_orders
    GROUP BY 1
),

-- snap: the same snapshot, rebuilt here so the check does not rely on the view.
snap AS (
    SELECT
        GREATEST(
            MAX(order_purchase_timestamp),
            MAX(order_approved_at),
            MAX(order_delivered_carrier_date),
            MAX(order_delivered_customer_date)
        ) AS cut_off
    FROM core.orders
),

-- old: the K4 numbers by month straight from core.orders, as in sql/kpi_02.
old AS (
    SELECT
        DATE_TRUNC('month', o.order_purchase_timestamp)::date AS month,
        COUNT(*) AS total,
        COUNT(*) FILTER (
            WHERE o.order_delivered_customer_date IS NULL
            AND o.order_estimated_delivery_date < s.cut_off
        ) AS overdue
    FROM core.orders AS o
    CROSS JOIN snap AS s
    GROUP BY 1
)

-- Rows in one list and not in the other, each way, and the number of months on each side.
SELECT
    (SELECT COUNT(*) FROM (
        SELECT * FROM v
        EXCEPT
        SELECT * FROM old
    ) AS a) AS in_view_not_old,
    (SELECT COUNT(*) FROM (
        SELECT * FROM old
        EXCEPT
        SELECT * FROM v
    ) AS b) AS in_old_not_view,
    (SELECT COUNT(*) FROM v) AS n_view,
    (SELECT COUNT(*) FROM old) AS n_old;
