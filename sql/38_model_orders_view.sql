-- Grain: one row per delivered order (core.v_delivered), with the state and the review fields the Power BI model needs.
-- Expected: 96,470 rows and 96,470 distinct orders, 6,534 late; usable 95,635, no_score 646, conflicting 189, z_unexpected 0;
--   avg_score 4.158, pct_1_2 12.77, 27 states (M-75). Any other number is a fail.
-- Reads core.v_delivered (M-41); the review rules follow M-05, M-06 and M-08 and give the K8 and K9 values of sql/kpi_05.
-- Not imported into Power BI; read by core.v_order_fact (M-97).
CREATE OR REPLACE VIEW core.v_model_orders AS
-- r: one row per order that has reviews; lo and hi are its lowest and highest score, so lo <> hi means conflicting (M-06).
WITH r AS (
    SELECT
        order_id,
        MIN(review_score) AS lo,
        MAX(review_score) AS hi
    FROM core.reviews
    GROUP BY order_id
),

-- g: every delivered order once, with its state and one label for its reviews.
g AS (
    SELECT
        v.order_id,
        v.order_purchase_timestamp::date AS purchase_date,
        v.is_late,
        c.customer_state,
        r.lo,
        -- one CASE labels each order once; a review row with an empty score falls to z_unexpected, which must stay 0
        CASE
            WHEN r.order_id IS NULL THEN 'no_score'
            WHEN r.lo <> r.hi THEN 'conflicting'
            WHEN r.lo = r.hi THEN 'usable'
            ELSE 'z_unexpected'
        END AS review_group
    FROM core.v_delivered AS v
    -- orders is only the way to customer_id, and customers gives the state (as in sql/17)
    JOIN core.orders AS o ON o.order_id = v.order_id
    JOIN core.customers AS c ON c.customer_id = o.customer_id
    -- LEFT JOIN, so the 646 delivered orders with no review stay in
    LEFT JOIN r ON r.order_id = v.order_id
)

-- review_score is filled only for usable reviews, so an average in Power BI skips the other 835 orders (95,635 + 646 + 189 = 96,470).
SELECT
    order_id,
    purchase_date,
    is_late,
    customer_state,
    review_group,
    CASE WHEN review_group = 'usable' THEN lo END AS review_score
FROM g;

-- Check, run once after the view exists. Fails on any number other than the Expected line (n_orders below n means duplicates).
SELECT
    COUNT(*) AS n,
    COUNT(DISTINCT order_id) AS n_orders,
    COUNT(*) FILTER (WHERE is_late) AS n_late,
    COUNT(*) FILTER (WHERE review_group = 'usable') AS n_usable,
    COUNT(*) FILTER (WHERE review_group = 'no_score') AS n_no_score,
    COUNT(*) FILTER (WHERE review_group = 'conflicting') AS n_conflicting,
    COUNT(*) FILTER (WHERE review_group = 'z_unexpected') AS n_z_unexpected,
    ROUND(AVG(review_score), 3) AS avg_score,
    ROUND(100.0 * COUNT(*) FILTER (WHERE review_score <= 2) / COUNT(review_score), 2) AS pct_1_2,
    COUNT(DISTINCT customer_state) AS n_state
FROM core.v_model_orders;
