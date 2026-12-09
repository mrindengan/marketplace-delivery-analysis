-- Grain: input = one row per order in core.v_order_fact; output = one row of totals, only when a total is not the recorded one (0 rows = pass).
-- Expected: 0 rows. Recorded (M-97): 99,441 orders; 96,470 delivered, 6,534 late, 2,961 overdue, 0 without a state;
--   95,195 one-seller, 6,521 of them late; review groups 95,635 usable, 646 no_score, 189 conflicting, 2,971 not_delivered.
--   New columns (M-108, M-110; sql/42 Check 2, run 8 Dec 2026): 96,470 with delivery days; K6 median 10; K7 mean 10.62, median 7;
--   94,496 with a km, 1,974 delivered without one; bands (labels of M-132, sql/42) 24,343 / 24,353 / 22,241 / 14,897 / 8,662; seller late 1,459 by day,
--   1,812 by exact time (D-24); 0 z_unexpected.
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
        COUNT(*) FILTER (WHERE review_group = 'not_delivered') AS n_not_delivered,
        COUNT(delivery_days) AS n_days,
        PERCENTILE_CONT(0.5) WITHIN GROUP (ORDER BY delivery_days) AS k6_median,
        ROUND(AVG(days_late) FILTER (WHERE is_late), 2) AS k7_mean,
        PERCENTILE_CONT(0.5) WITHIN GROUP (ORDER BY days_late) FILTER (WHERE is_late) AS k7_median,
        COUNT(km) AS n_km,
        COUNT(*) FILTER (WHERE is_delivered AND km IS NULL) AS n_no_km,
        COUNT(*) FILTER (WHERE distance_band = 'Under 200 km') AS n_b1,
        COUNT(*) FILTER (WHERE distance_band = '200 to under 450 km') AS n_b2,
        COUNT(*) FILTER (WHERE distance_band = '450 to under 800 km') AS n_b3,
        COUNT(*) FILTER (WHERE distance_band = '800 to under 1,500 km') AS n_b4,
        COUNT(*) FILTER (WHERE distance_band = '1,500 km and over') AS n_b5,
        COUNT(*) FILTER (WHERE d24_group = 'seller_late') AS n_seller_late_day,
        COUNT(*) FILTER (WHERE seller_late_clock) AS n_seller_late_clock,
        COUNT(*) FILTER (WHERE distance_band = 'z_unexpected' OR d24_group = 'z_unexpected') AS n_z_unexpected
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
    OR n_not_delivered <> 2971
    OR n_days <> 96470
    OR k6_median <> 10
    OR k7_mean <> 10.62
    OR k7_median <> 7
    OR n_km <> 94496
    OR n_no_km <> 1974
    OR n_b1 <> 24343
    OR n_b2 <> 24353
    OR n_b3 <> 22241
    OR n_b4 <> 14897
    OR n_b5 <> 8662
    OR n_seller_late_day <> 1459
    OR n_seller_late_clock <> 1812
    OR n_z_unexpected <> 0;
