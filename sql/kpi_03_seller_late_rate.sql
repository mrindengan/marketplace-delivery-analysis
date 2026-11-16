-- Grain: input = one row per delivered one-seller order (core.v_one_seller); output = one row per ranked seller (at least 30 orders, M-42(c)), then one check row of totals, then the contribution list (one row per ranked seller, M-48) and its check row.
-- Expected: 615 sellers; 79,176 orders; 5,436 late of 6,534 (83.2%); the split columns add up to the late orders (split_gap 0); each split total stays under its D-24 bound (seller_late_day 1,459; seller_late_clock 1,812; after_handover 5,061; cannot_split 1). Contribution list (M-51): the same 615 sellers; running_share_pct ends at 83.20 (5,436 of 6,534), not 100, because sellers under 30 orders are not listed; its check row gives n_listed 615, total_late 5,436, l_complete 33. Fails if n_listed or total_late differ from the scoreboard check row, or if the last running share is not 83.20.
-- sb is a temporary table: it lives until psql is closed and holds the finished scoreboard, so the table and the check row below read the same result.
DROP TABLE IF EXISTS pg_temp.sb;
CREATE TEMP TABLE sb AS
WITH g AS (
    SELECT  seller_id,
            is_late,
            -- One label per order; the first WHEN that is true wins. A missing carrier date is tested first, because a comparison with NULL is never true.
            CASE
                WHEN NOT is_late THEN 'on_time'
                WHEN order_delivered_carrier_date IS NULL THEN 'cannot_split'
                WHEN order_delivered_carrier_date::date > due::date THEN 'seller_late'
                WHEN order_delivered_carrier_date::date <= due::date THEN 'after_handover'
                ELSE 'z_unexpected'  -- must stay at 0; a surprise would show up as split_gap above 0
            END AS grp,
            -- Exact-time rule (D-24): true if the hand-over timestamp is after the deadline timestamp; NULL when there is no carrier date.
            order_delivered_carrier_date > due AS past_clock
    FROM core.v_one_seller
),
-- One row per seller: all orders, the late ones, and the D-24 split of the late ones (day rule leads, clock rule beside it).
s AS (
    SELECT  seller_id,
        COUNT(*) AS n_orders,
        COUNT(*) FILTER (WHERE is_late) AS n_late,
        COUNT(*) FILTER (WHERE grp = 'seller_late') AS seller_late_day,
        COUNT(*) FILTER (WHERE is_late AND past_clock) AS seller_late_clock,
        COUNT(*) FILTER (WHERE grp = 'after_handover') AS after_handover,
        COUNT(*) FILTER (WHERE grp = 'cannot_split') AS cannot_split
    FROM g
    GROUP BY seller_id
),
-- Late delivered orders of all sellers (6,534): the denominator of the share column.
a AS (
    SELECT COUNT(*) AS all_late
    FROM core.v_delivered
    WHERE is_late
),
r AS (
    SELECT  s.seller_id,
            s.n_orders,
            n_late,
            ROUND(100.0 * s.n_late / s.n_orders, 2) AS late_pct,
            ROUND(100.0 * s.n_late / a.all_late, 2) AS share_late_pct,
            s.seller_late_day,
            s.seller_late_clock,
            s.after_handover,
            s.cannot_split,
            a.all_late,
            -- RANK on the exact ratio, then orders; no seller_id here, so equal rate and equal orders share a place (M-43, replaces M-42(b)).
            -- two sellers share place 10 at min 30 (7 late of 34 orders), so equal rate and equal orders get the same pos; seller_id is only used to print in order.
            RANK() OVER (ORDER BY n_late::numeric / n_orders DESC, n_orders DESC) AS pos
    FROM s
    -- a has one row, so every seller row just gets all_late beside it.
    CROSS JOIN a
    WHERE s.n_orders >= 30  -- ranked sellers only: at least 30 delivered one-seller orders (D-09, D-27)
)
SELECT * FROM r;
-- The scoreboard: one row per ranked seller, in place order (M-42(c) columns).
SELECT  seller_id,
        n_orders,
        n_late,
        late_pct,
        share_late_pct,
        seller_late_day,
        seller_late_clock,
        after_handover,
        cannot_split,
        pos
FROM sb
ORDER BY pos, seller_id;

-- Check row: compare with the Expected line at the top.
SELECT  COUNT(*) AS n_ranked,
        SUM(n_orders) AS total_orders,
        SUM(n_late) AS total_late,
        MAX(all_late) AS all_late,
        ROUND(100.0 * SUM(n_late) / MAX(all_late), 1) AS share_pct,
        SUM(seller_late_day) AS total_seller_late_day,
        SUM(seller_late_clock) AS total_seller_late_clock,
        SUM(after_handover) AS total_after_handover,
        SUM(cannot_split) AS total_cannot_split,
        SUM(n_late) - SUM(seller_late_day) - SUM(after_handover) - SUM(cannot_split) AS split_gap
FROM sb;

-- Contribution list (M-48, M-51): one row per ranked seller, most late orders first, then higher late rate; equal ones share a place (M-44).
-- A seller's contribution is its late-order count (volume x rate). Sellers under 30 orders are not on the list (D-09), so the running share ends at 83.20 and not 100; their 1,085 late orders are counted in M-47.
-- running_share_pct adds the late orders from place 1 down to this row (named ROWS frame) and divides by all 6,534 late orders.
-- complete = true when n_late > 29: a seller under 30 orders cannot have more than 29 late orders, so no unlisted seller can sit above a complete row (M-50). Expected: 33 such rows.
WITH l AS (
    SELECT  seller_id,
            n_orders,
            n_late,
            all_late,
            RANK() OVER (ORDER BY n_late DESC, n_late::numeric / n_orders DESC) AS cpos
    FROM sb
)
SELECT  cpos,
        seller_id,
        n_orders,
        n_late,
        ROUND(100.0 * n_late / n_orders, 2) AS late_pct,
        ROUND(100.0 * n_late / all_late, 2) AS share_late_pct,
        ROUND(100.0 * SUM(n_late) OVER (ORDER BY cpos, seller_id ROWS BETWEEN UNBOUNDED PRECEDING AND CURRENT ROW) / all_late, 2) AS running_share_pct,
        n_late > 29 AS complete
FROM l
ORDER BY cpos, seller_id;

-- Check row for the list: n_listed and total_late must equal the scoreboard check row (615 and 5,436); l_complete is L of M-50 (33).
SELECT  COUNT(*) AS n_listed,
        SUM(n_late) AS total_late,
        COUNT(*) FILTER (WHERE n_late > 29) AS l_complete
FROM sb;