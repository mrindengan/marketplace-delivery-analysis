-- Grain: input = core.v_seller (one row per seller with a delivered one-seller order) and core.v_order_fact; output = one row of totals, only when a total is not the recorded one (0 rows = pass).
-- Expected: 0 rows. Recorded (sql/45, run 8 Dec 2026; M-111, M-51, M-42, M-43, sql/kpi_03): 2,948 rows and 2,948 sellers; 615 ranked, 2,333 not;
--   0 without a state; 0 unranked with a place; 1 seller at place 1 and 11 in places 1 to 10; the ranked sellers hold 79,176 orders,
--   5,436 late, 1,117 seller late by day and 1,420 by exact time. The comparison with sql/kpi_03 (Check 3 of sql/45) is not here:
--   it needs the temporary table that sql/kpi_03 leaves in a psql window.
-- Fails if: a row comes back; it shows the actual totals.
-- the list on its own
WITH list_totals AS (
    SELECT
        COUNT(*) AS n_rows,
        COUNT(DISTINCT seller_id) AS n_sellers,
        COUNT(*) FILTER (WHERE is_ranked) AS n_ranked,
        COUNT(*) FILTER (WHERE NOT is_ranked) AS n_unranked,
        COUNT(*) FILTER (WHERE seller_state IS NULL) AS n_no_state,
        COUNT(*) FILTER (WHERE NOT is_ranked AND rank_rate IS NOT NULL) AS n_unranked_with_rank,
        COUNT(*) FILTER (WHERE rank_rate = 1) AS n_place_1,
        COUNT(*) FILTER (WHERE rank_rate <= 10) AS n_top_10
    FROM core.v_seller
),

-- the orders of the ranked sellers (v_order_fact has a seller_id only on one-seller orders)
ranked_orders AS (
    SELECT
        COUNT(*) AS n_orders,
        COUNT(*) FILTER (WHERE f.is_late) AS n_late,
        COUNT(*) FILTER (WHERE f.d24_group = 'seller_late') AS n_seller_late_day,
        COUNT(*) FILTER (WHERE f.seller_late_clock) AS n_seller_late_clock
    FROM core.v_seller AS v
    JOIN core.v_order_fact AS f ON f.seller_id = v.seller_id
    WHERE v.is_ranked
)

-- each CTE has one row, so the CROSS JOIN gives one row of all totals
SELECT *
FROM list_totals
CROSS JOIN ranked_orders
WHERE
    n_rows <> 2948
    OR n_sellers <> 2948
    OR n_ranked <> 615
    OR n_unranked <> 2333
    OR n_no_state <> 0
    OR n_unranked_with_rank <> 0
    OR n_place_1 <> 1
    OR n_top_10 <> 11
    OR n_orders <> 79176
    OR n_late <> 5436
    OR n_seller_late_day <> 1117
    OR n_seller_late_clock <> 1420;
