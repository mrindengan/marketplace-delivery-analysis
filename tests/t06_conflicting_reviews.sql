-- Grain: input = one row per order whose reviews differ in any way (lowest and highest score are not equal), taken from every order in core.reviews, delivered or not; output = one row of counts, only when a count is not the recorded one (0 rows = pass).
-- Expected: 0 rows. Recorded: n_conflicting 202, n_delivered 189, n_not_delivered 13, n_unexpected 0 (M-62; the 202 is the count of M-06, the 189 is the delivered population of K8 to K10).
-- Fails if: a row comes back; it shows the actual counts. n_unexpected above 0 means a review points to an order that is missing from core.orders.
-- AI-drafted from M-65 at my request (query written by Claude; I read it and ran it).
WITH rated AS (
    SELECT  order_id
    FROM core.reviews
    GROUP BY order_id
    HAVING MIN(review_score) <> MAX(review_score)
),
-- Label: delivered = in the shared view core.v_delivered; not_delivered = in core.orders but not in the view; z_unexpected = not in core.orders (must stay 0).
lab AS (
    SELECT  CASE
                WHEN v.order_id IS NOT NULL THEN 'delivered'
                WHEN o.order_id IS NOT NULL THEN 'not_delivered'
                ELSE 'z_unexpected'
            END AS grp
    FROM rated AS r
    LEFT JOIN core.orders AS o ON o.order_id = r.order_id
    LEFT JOIN core.v_delivered AS v ON v.order_id = r.order_id
),
-- One pass: the total and one count per label.
totals AS (
    SELECT  COUNT(*) AS n_conflicting,
            COUNT(*) FILTER (WHERE grp = 'delivered') AS n_delivered,
            COUNT(*) FILTER (WHERE grp = 'not_delivered') AS n_not_delivered,
            COUNT(*) FILTER (WHERE grp = 'z_unexpected') AS n_unexpected
    FROM lab
)
SELECT  *
FROM totals
WHERE n_conflicting <> 202
    OR n_delivered <> 189
    OR n_not_delivered <> 13
    OR n_unexpected <> 0;
