-- Grain: input = one row per order in core.v_order_fact; output = one row of totals, only when a total is not the recorded one (0 rows = pass).
-- Expected: 0 rows. Recorded (M-97): 99,441 orders; 96,470 delivered, 6,534 late, 2,961 overdue, 0 without a state;
--   95,195 one-seller, 6,521 of them late; review groups 95,635 usable, 646 no_score, 189 conflicting, 2,971 not_delivered.
-- Fails if: a row comes back; it shows the actual totals.
WITH totals AS (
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
    FROM core.v_order_fact
)

SELECT *
FROM totals
WHERE
    n <> 99441
    OR n_orders <> 99441
    OR n_delivered <> 96470
    OR n_late <> 6534
    OR n_overdue <> 2961
    OR n_no_state <> 0
    OR n_one_seller <> 95195
    OR n_seller_late <> 6521
    OR n_usable <> 95635
    OR n_no_score <> 646
    OR n_conflicting <> 189
    OR n_not_delivered <> 2971;
