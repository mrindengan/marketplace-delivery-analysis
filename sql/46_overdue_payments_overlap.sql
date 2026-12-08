-- Grain: input = one row per order in core.v_order_fact (all 99,441, any status), labelled from core.payments; output = one row of counts.
-- Expected: 99,441 orders; 2,961 overdue (K4, t11); 2,961 with several payment rows (M-57, t05). n_both is the result and has no expected value;
--   if the first three differ, n_both cannot be read.
-- Pass rule, fixed before the run (open-items F, triage 7 Dec 2026): the overlap is only reported; if the two groups are the same orders
--   (n_both 2,961), it goes to M-85 (the unknown cause) as a lead, not a finding.
-- Result (run 8 Dec 2026): n_both 86, so the two groups are not the same orders.
-- p: orders with more than one payment row (HAVING filters the groups after GROUP BY).
WITH p AS (
    SELECT order_id
    FROM core.payments
    GROUP BY order_id
    HAVING COUNT(*) > 1
),

-- g: every order once, with both labels; LEFT JOIN, so orders with one payment (or none) stay in.
g AS (
    SELECT
        f.order_id,
        f.is_overdue,
        p.order_id IS NOT NULL AS has_several_payments
    FROM core.v_order_fact AS f
    LEFT JOIN p ON p.order_id = f.order_id
)

SELECT
    COUNT(*) AS n_orders,
    COUNT(*) FILTER (WHERE is_overdue) AS n_overdue,
    COUNT(*) FILTER (WHERE has_several_payments) AS n_several_payments,
    COUNT(*) FILTER (WHERE is_overdue AND has_several_payments) AS n_both
FROM g;
