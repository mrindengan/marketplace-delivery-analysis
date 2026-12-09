-- Grain: input = one row per delivered one-seller order (core.v_order_fact where is_one_seller, 95,195 orders);
--   output = one row per slice value: one 'whole' row, one 'state' row per customer state (27) and one 'year' row per purchase year (3); 31 rows.
-- Expected: the 'whole' row is 2,948 sellers, 615 kept (30 or more orders), 79,176 kept orders and 95,195 all orders (sql/kpi_03, M-51);
--   the 27 state rows add up to 95,195 all_orders, and so do the 3 year rows. Fails if the whole row differs, if the state rows or the
--   year rows do not add up to 95,195, or if any val is empty (an order with no state or no purchase date).
-- Read-only trial check for page 3 (M-110, M-147): how many sellers keep 30 orders inside one customer state or one purchase year.
--   A seller is counted once per slice, so n_kept added up over the states counts seller-state pairs, not sellers.
WITH slices AS (
    -- Every order is repeated once per slice it belongs to (the whole period, its customer state, its purchase year),
    -- so one pass counts all three. WHERE keeps the delivered one-seller orders, the only orders that carry a seller_id.
    SELECT
        f.seller_id,
        v.kind,
        v.val
    FROM core.v_order_fact AS f
    CROSS JOIN
        LATERAL (
            VALUES
            ('whole', 'all'),
            ('state', f.customer_state),
            ('year', EXTRACT(YEAR FROM f.purchase_date)::int::text)
        ) AS v (kind, val)
    WHERE f.is_one_seller
),

-- Orders of each seller inside each slice.
per_seller AS (
    SELECT
        seller_id,
        kind,
        val,
        COUNT(*) AS n
    FROM slices
    GROUP BY seller_id, kind, val
)

-- n_sellers: sellers with at least one order in the slice; n_kept: those with 30 or more (D-09);
-- kept_orders: their orders; all_orders: every order in the slice, the total the checks use.
SELECT
    kind,
    val,
    COUNT(*) AS n_sellers,
    COUNT(*) FILTER (WHERE n >= 30) AS n_kept,
    COALESCE(SUM(n) FILTER (WHERE n >= 30), 0) AS kept_orders,
    SUM(n) AS all_orders
FROM per_seller
GROUP BY kind, val
ORDER BY kind, val;
