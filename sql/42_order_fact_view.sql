-- Grain: one row per order, all 99,441 orders in any status, with the delivered, late, overdue and one-seller flags and the review group (M-97);
--   since 8 Dec 2026 also the delivery, promised and late days, km and distance band (M-108) and the D-24 label (M-110);
--   since 9 Dec 2026 the distance band is reader text with a distance_band_order column (M-132, M-138).
-- Expected: 99,441 rows and 99,441 distinct orders; 96,470 delivered, 6,534 late, 2,961 overdue, 0 without a state;
--   95,195 one-seller, 6,521 of them late; review groups 95,635 usable, 646 no_score, 189 conflicting, 2,971 not_delivered (Check 1).
--   Check 2: 96,470 orders with delivery days; K6 median 10; K7 mean 10.62 and median 7 (sql/kpi_04); 94,496 with a km and 1,974 delivered without one;
--   bands 24,343 / 24,353 / 22,241 / 14,897 / 8,662 (sql/16, M-33; "Under 200 km" to "1,500 km and over", M-132); seller late 1,459 by day and 1,812 by exact time (D-24); 0 z_unexpected.
--   Any other number is a fail.
-- Source of the one Power BI order table `Orders`. Reads core.v_k4_orders (all orders), core.v_model_orders (delivered), core.v_one_seller,
--   core.v_delivered (the dates) and core.order_km (the km).
-- New columns go at the end: CREATE OR REPLACE VIEW matches columns by position, not by name.
CREATE OR REPLACE VIEW core.v_order_fact AS
-- bk (M-132, M-138): the M-33 edges are written once and give a band number; an empty km is tested first and stays empty
-- (1,974 delivered orders, M-108), because sql/16's ELSE would have put it in the farthest band. 99 is the z_unexpected tripwire.
WITH bk AS (
    SELECT
        order_id,
        CASE
            WHEN km IS NULL THEN NULL
            WHEN km < 200 THEN 1
            WHEN km < 450 THEN 2
            WHEN km < 800 THEN 3
            WHEN km < 1500 THEN 4
            WHEN km >= 1500 THEN 5
            ELSE 99
        END AS band_no
    FROM core.order_km
)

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
    s.order_delivered_carrier_date,
    -- Days (M-108): filled for delivered orders only, because core.v_delivered holds only those; days_late is negative when an order came early.
    d.order_delivered_customer_date::date - d.order_purchase_timestamp::date AS delivery_days,
    d.order_estimated_delivery_date::date - d.order_purchase_timestamp::date AS promised_days,
    d.order_delivered_customer_date::date - d.order_estimated_delivery_date::date AS days_late,
    g.km,
    -- Distance band (M-132): the label comes from the lookup l below, joined on the band number of bk.
    l.band_label AS distance_band,
    -- D-24 label (M-110): one label per delivered one-seller order, the same CASE as sql/kpi_03; empty for every other order.
    -- A missing carrier date is tested before the date tests, because a comparison with NULL is never true.
    CASE
        WHEN s.order_id IS NULL THEN NULL
        WHEN NOT s.is_late THEN 'on_time'
        WHEN s.order_delivered_carrier_date IS NULL THEN 'cannot_split'
        WHEN s.order_delivered_carrier_date::date > s.due::date THEN 'seller_late'
        WHEN s.order_delivered_carrier_date::date <= s.due::date THEN 'after_handover'
        ELSE 'z_unexpected'
    END AS d24_group,
    -- Exact-time rule beside it (D-24): handed over after the deadline timestamp; empty when there is no carrier date.
    s.is_late AND s.order_delivered_carrier_date > s.due AS seller_late_clock,
    -- Sort key of the band (M-132): 1 to 5, near to far; empty where km is empty.
    b.band_no AS distance_band_order
FROM core.v_k4_orders AS k
LEFT JOIN core.v_model_orders AS m ON m.order_id = k.order_id
LEFT JOIN core.v_one_seller AS s ON s.order_id = k.order_id
LEFT JOIN core.v_delivered AS d ON d.order_id = k.order_id
LEFT JOIN core.order_km AS g ON g.order_id = k.order_id
LEFT JOIN bk AS b ON b.order_id = k.order_id
LEFT JOIN (
    VALUES
    (1, 'Under 200 km'),
    (2, '200 to under 450 km'),
    (3, '450 to under 800 km'),
    (4, '800 to under 1,500 km'),
    (5, '1,500 km and over'),
    (99, 'z_unexpected')
) AS l (band_no, band_label) ON l.band_no = b.band_no;

-- Check 1: the totals of M-97. Fails on any number other than the Expected line.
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

-- Check 2: the new columns (M-108, M-110). COUNT(column) skips empty values. Fails on any number other than the Expected line.
SELECT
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
FROM core.v_order_fact;
