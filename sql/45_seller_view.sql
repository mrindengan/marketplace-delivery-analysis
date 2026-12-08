-- Grain: one row per seller with at least one delivered one-seller order (core.v_one_seller): id, state, ranked yes/no
--   (30 or more such orders over the whole period, D-09, D-27) and two places among the ranked: late rate (M-43) and late orders (M-44).
-- Expected: Check 1: 2,948 rows and 2,948 sellers; 615 ranked, 2,333 not (M-51, M-111); 0 without a state; 0 unranked with a place;
--   1 seller at place 1 and 11 in places 1 to 10 (M-42, M-43). Check 2: the ranked sellers hold 79,176 orders, 5,436 late,
--   1,117 seller late by day and 1,420 by exact time (sql/kpi_03, D-24, M-110). Check 3: 0 and 0. Any other number is a fail.
-- Source of the Power BI table `Seller`, linked one-to-many to Orders[seller_id] (M-111). Descriptions only: the counts in c are used
--   to label and place each seller and are not output; Power BI counts with its measures, so nothing is counted in two places (M-111).
CREATE OR REPLACE VIEW core.v_seller AS
-- c: one row per seller, its delivered one-seller orders and the late ones.
WITH c AS (
    SELECT
        seller_id,
        COUNT(*) AS n_orders,
        COUNT(*) FILTER (WHERE is_late) AS n_late
    FROM core.v_one_seller
    GROUP BY seller_id
),

-- r: places among the ranked only. WHERE runs before RANK, so a seller under 30 never takes a place.
-- RANK on the exact ratio, then orders (M-43); late orders, then the ratio (M-44). Equal values share a place.
r AS (
    SELECT
        seller_id,
        RANK() OVER (ORDER BY n_late::numeric / n_orders DESC, n_orders DESC) AS rank_rate,
        RANK() OVER (ORDER BY n_late DESC, n_late::numeric / n_orders DESC) AS rank_late
    FROM c
    WHERE n_orders >= 30
)

SELECT
    c.seller_id,
    sl.seller_state,
    c.n_orders >= 30 AS is_ranked,
    r.rank_rate,
    r.rank_late
FROM c
JOIN core.sellers AS sl ON sl.seller_id = c.seller_id
-- LEFT JOIN: sellers under 30 keep their row, with empty places.
LEFT JOIN r ON r.seller_id = c.seller_id;

-- Check 1: the list on its own. n_unranked_with_rank above 0 means the 30 rule ran after the ranking; n_top_10 of 10 means place 10 lost its tie.
SELECT
    COUNT(*) AS n_rows,
    COUNT(DISTINCT seller_id) AS n_sellers,
    COUNT(*) FILTER (WHERE is_ranked) AS n_ranked,
    COUNT(*) FILTER (WHERE NOT is_ranked) AS n_unranked,
    COUNT(*) FILTER (WHERE seller_state IS NULL) AS n_no_state,
    COUNT(*) FILTER (WHERE NOT is_ranked AND rank_rate IS NOT NULL) AS n_unranked_with_rank,
    COUNT(*) FILTER (WHERE rank_rate = 1) AS n_place_1,
    COUNT(*) FILTER (WHERE rank_rate <= 10) AS n_top_10
FROM core.v_seller;

-- Check 2: the orders of the ranked sellers, the M-111 test done in SQL before Power BI. v_order_fact has a seller_id only on one-seller orders.
SELECT
    COUNT(*) AS n_orders,
    COUNT(*) FILTER (WHERE f.is_late) AS n_late,
    COUNT(*) FILTER (WHERE f.d24_group = 'seller_late') AS n_seller_late_day,
    COUNT(*) FILTER (WHERE f.seller_late_clock) AS n_seller_late_clock
FROM core.v_seller AS v
JOIN core.v_order_fact AS f ON f.seller_id = v.seller_id
WHERE v.is_ranked;

-- Check 3: both places (late rate and late orders) against sql/kpi_03, both ways (EXCEPT). Run sql/kpi_03_seller_late_rate.sql first in the same psql
--   window: it leaves the temporary table pg_temp.sb, which lives until psql is closed.
WITH k AS (
    SELECT
        seller_id,
        pos AS rank_rate,
        -- the contribution order of sql/kpi_03 (CTE l, M-44, M-48), computed on the stored scoreboard
        RANK() OVER (ORDER BY n_late DESC, n_late::numeric / n_orders DESC) AS rank_late
    FROM pg_temp.sb
),

v AS (
    SELECT
        seller_id,
        rank_rate,
        rank_late
    FROM core.v_seller
    WHERE is_ranked
)

SELECT
    'in_view_not_kpi03' AS direction,
    COUNT(*) AS n_rows
FROM (
    SELECT * FROM v
    EXCEPT
    SELECT * FROM k
) AS a
UNION ALL
SELECT
    'in_kpi03_not_view',
    COUNT(*)
FROM (
    SELECT * FROM k
    EXCEPT
    SELECT * FROM v
) AS b;
