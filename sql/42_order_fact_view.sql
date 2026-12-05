-- Grain: one row per order, all 99,441 orders in any status, with the delivered, late, overdue and one-seller flags and the review group (M-97).
-- Expected: 99,441 rows and 99,441 distinct orders; 96,470 delivered, 6,534 late, 2,961 overdue, 0 without a state;
--   95,195 one-seller, 6,521 of them late; review groups 95,635 usable, 646 no_score, 189 conflicting, 2,971 not_delivered. Any other number is a fail.
-- Source of the one Power BI order table `Orders`. Reads core.v_k4_orders (all orders), core.v_model_orders (delivered) and core.v_one_seller.
-- New columns go at the end: CREATE OR REPLACE VIEW matches columns by position, not by name.
CREATE OR REPLACE VIEW core.v_order_fact AS
SELECT
    k.order_id,
    k.purchase_date,
    k.customer_state,
    k.is_overdue,
    m.order_id IS NOT NULL AS is_delivered,
    m.is_late,
    s.order_id IS NOT NULL AS is_one_seller,
    s.seller_id,
    s.due,
    COALESCE(m.review_group, 'not_delivered') AS review_group,
    m.review_score,
    s.order_approved_at,
    s.order_delivered_carrier_date
FROM core.v_k4_orders AS k
LEFT JOIN core.v_model_orders AS m ON m.order_id = k.order_id
LEFT JOIN core.v_one_seller AS s ON s.order_id = k.order_id;

SELECT
    COUNT(*) AS n,
    COUNT(DISTINCT order_id) AS n_orders,
    COUNT(*) FILTER (WHERE is_delivered) AS n_delivered,
    COUNT(*) FILTER (WHERE is_late) AS n_late,
    COUNT(*) FILTER (WHERE is_overdue) AS n_overdue,
    COUNT(*) FILTER (WHERE customer_state IS NULL) AS n_no_state,
    COUNT(*) FILTER (WHERE is_one_seller) AS n_one_seller,
    COUNT(*) FILTER (WHERE is_one_seller AND is_late) AS n_seller_late,
    COUNT(*) FILTER (WHERE review_group = 'usable') AS n_usable,
    COUNT(*) FILTER (WHERE review_group = 'no_score') AS n_no_score,
    COUNT(*) FILTER (WHERE review_group = 'conflicting') AS n_conflicting,
    COUNT(*) FILTER (WHERE review_group = 'not_delivered') AS n_not_delivered
FROM core.v_order_fact;
