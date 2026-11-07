# Decision index

One line per decision, for quick lookup. AI-drafted from `docs/decisions.md` (derived text, adds nothing new). If this file and the full record disagree, the record wins. Add a line here whenever a new D or M entry is added.

## Key numbers
- Orders 99,441. Delivered orders with a delivery date (K6 population) 96,470. Late orders 6,534 by calendar date (7,826 by exact timestamp) on the 96,470 (D-07; `sql/kpi_01`); the notebook's 6,535 and 7,827 were on the earlier 96,476 base.
- Order items 112,650. Products 32,951. Review rows 99,224; review rows on delivered orders 96,353.

## Major decisions (D)
- **D-01** Levers: fund all three in priority order (option B).
- **D-02** Success metric: late rate.
- **D-03** No promised target.
- **D-04** Out of scope.
- **D-05** Persona and decision frame.
- **D-06** Multi-seller orders in seller KPIs: option C.
- **D-07** Late = delivered day after promised day, compared as calendar dates; delivery on the promised day is on time.
- **D-08** Late-rate denominator: option D with guard G2.
- **D-09** Seller minimum-order threshold: 30.
- **D-10** The 2 untranslated categories get hand-added English labels in `core` (71 from the file + 2 = 73).
- **D-11** No P1-lite: all 9 tables, finish by Sun 15 Nov or earlier.
- **D-12** The 1,382 date-conflict orders are kept; one flag per date pair; a missing date is not a conflict.
- **D-13** Early reviews are kept; late orders reviewed while waiting (1.84, 13.5 days late) are shown next to late orders reviewed after arrival (3.53) and on time (4.29); K10 two ways; wording "scored lower".
- **D-14** The 610 products with no category (1,603 items, 1.4%) form one group, "Uncategorised", shown with its size.
- **D-15** Region question = straight-line km between seller and customer zip-prefix points; multi-seller orders (1,275 of 96,470 delivered) left out of the distance analysis only, option A.
- **D-16** Zip-prefix location = median of its points; prefixes with under 80% of points within 50 km of the median (138), and orders with no location, are left out of the distance analysis and counted (698 of 95,195, 0.73%); provisional, verdict holds.
- **D-17** The 159 DF orders whose customer prefix has no location (65 prefixes) stay out of the distance analysis and are flagged, option A; no fallback centre.
- **D-18** One impossible-distance order (8,678 km; customer prefix 83252 sits in Iberia with 2 points) is left out by name, option B; no new rule. Tally left out of the distance analysis: 1,974 of 96,470 (2.05%).
- **D-19** D-15 test: the median journey time (carrier hand-over to delivery) rises with straight-line km across the five bands (3, 7, 8, 10, 14 days; means 3.9 to 17.1); the median is used because the late tail pulls the mean; km is a coarse proxy; final.
- **D-20** The late rate is higher in the farther bands (4.58%, 6.47%, 7.27%, 7.57%, 11.72%) on 94,496 one-seller orders; the promise grows with distance too (16 to 33 median days); association only, state, category and seller not separated; final.
- **D-21** By-state table by customer state: all 27 states shown with the order count beside every rate, sorted by late orders; states under 100 delivered orders (RR, AP, AC) marked small; none under 30; final.
- **D-22** Late orders pile up in SP (1,820 late, 27.85% of late orders, rate 4.49%) and RJ (1,495, 22.88%, rate 12.11%); the table shows where, not why; delivered orders only; framing and recommendations are not part of Step 5; final.
- **D-23** Category table: an order counts in every category it contains (option A); the rows overlap (97,268 order-category pairs against 96,470 orders); the 780 mixed orders are late less often (2.18% against 6.81%); final.
- **D-24** Seller late: the calendar day leads (the D-07 day rule) and the exact-time count is shown beside it (option C); the deadline hour equals the approval hour on 78.8% of items; 112 deadlines before approval and 14 more than 46 days after are flagged limits; provisional.
- **D-25** The D-09 test (top 10 at 30 against 20 and 50) is decided by the late-rate list; the late-orders list is shown beside it and does not decide; six lists; the rule is fixed before the numbers; a fail opens a new D-09 entry; provisional.
- **D-26** D-09 stability test around 50 (compare the list at 50 with 40 and 70) and the counting rule: only names that still qualify count as changed; applied to the first test too (5 of 11 at 20 = fail, 0 of 4 at 50 = pass); D-25's count-all result stays; provisional.
- **D-27** D-09 stays at 30: the late-rate top 10 fails the stability test at 30 (5 of 11 at 20) and at 50 (4 of 10 at 40), so no gain from 50; every rate is shown with its order count and late-order count; memo states the limit; provisional.

## Minor decisions (M)
- **M-01** K4 is grouped by purchase month.
- **M-02** SQL file names for K1 to K5.
- **M-03** K6 = median calendar days from purchase to delivery, on the 96,470 delivered orders.
- **M-04** K7 = mean days late on late orders (mean 10.6, median 7, 6,534 orders).
- **M-05** The 646 delivered orders with no review are left out of the review KPIs only.
- **M-06** Multi-review orders: a shared score is kept; orders whose reviews differ are left out (202 orders).
- **M-07** K10 = mean score of on-time orders minus mean score of late orders.
- **M-08** Review KPIs use delivered orders with a usable review.
- **M-09** SQL file names for K6 to K10.
- **M-10** Load with `\copy` from psql, one line per table.
- **M-11** Primary keys: orders `order_id`; order_items (`order_id`, `order_item_id`); customers `customer_id`; sellers `seller_id`.
- **M-12** Rerun protection: `DROP TABLE IF EXISTS` and `TRUNCATE`.
- **M-13** Typed tables live in schema `core`.
- **M-14** Column types in `core`: ids text, money `numeric(10,2)`, timestamps as timestamp.
- **M-15** Key of `core.reviews` is (`review_id`, `order_id`).
- **M-16** Column types in `core.reviews`.
- **M-17** Products table; foreign key `order_items.product_id` to products added (0 orphans).
- **M-18** Category translation table, key `product_category_name`.
- **M-19** Payments table, key (`order_id`, `payment_sequential`); foreign key to orders.
- **M-20** Geolocation: no primary or foreign key; collapsing to one point per prefix is decided in D-16.
- **M-21** `NOT NULL` on `order_items.product_id`.
- **M-22** The data-quality log is `docs/data_quality_log.md`.
- **M-23** The 1 order delivered on its purchase day is kept.
- **M-24** Any-early rule for orders with an early and a later review.
- **M-25** The 1 delivered order with no payment row is kept.
- **M-26** The 383 zero-freight items are kept.
- **M-27** The 789 shared review_ids are kept (one person and one score each).
- **M-28** Prefix views `geo_prefix`, `geo_prefix_med`, `geo_agree` live in schema `core`.
- **M-29** DF check: 171 of 2,056 DF orders left out, 159 from missing customer locations.
- **M-30** Multi-seller sanity check (D-15): no flag line, the numbers are the caveat (gap median 111 km, 90th percentile 488 km, maximum 2,337 km; 1,262 orders).
- **M-31** Journey-time check before choosing (D-12): compare the median journey time of the pair-b orders with the others, decided after seeing the numbers.
- **M-32** Journey time leaves out only the 23 orders delivered before the carrier hand-over (option B); tally left out of the distance analysis at most 1,997 of 96,470 (2.07%).
- **M-33** Distance bands: 0, 200, 450, 800 and 1,500 km (five bands, under at each edge); exact quartile edges rejected.
- **M-34** By-state columns: delivered orders, late orders, late rate, share of all late orders; sorted by late orders; `sql/17_late_by_state.sql`.
- **M-35** Category key = English label (73 names, 73 distinct labels); no category = "Uncategorised"; `sql/18_multi_category_size.sql`.
- **M-36** Category table columns: orders containing the category, late orders, late rate, share of all late orders (denominator 6,534), mark; sorted by late orders; shares add to about 100.26%; `sql/20_late_by_category.sql`.
- **M-37** Categories under 100 delivered orders are marked small (22 of 74); all stay in the table.
- **M-38** Check before choosing for the `shipping_limit_date` split: `sql/21` and `sql/22`, and decide after seeing the numbers.
- **M-39** No rule is needed for orders with different `shipping_limit_date`: all 336 have several sellers; `sql/21` returns 0 rows for one-seller orders.
- **M-40** Odd deadlines (D-24): the 126 orders with a deadline before the approval (112) or more than 46 days after it (14) stay in the split and are stated as a limit (0.13% of 95,195); no extra pile.
- **M-41** Shared views `core.v_delivered` and `core.v_one_seller` (`sql/28_shared_views.sql`): the delivered rule is written once and `v_one_seller` is built on `v_delivered`; option B columns (carrier and approval dates in the first, the deadline `due` in the second); `CREATE OR REPLACE VIEW` keeps names and order and adds columns only at the end; checks passed on 6 Nov (96,470 and 6,534; 95,195 and 6,521; `EXCEPT` both ways 0 rows).
- **M-42** Seller scoreboard settings: a "change" in the D-09 test = a seller of the top 10 at 30 missing from the top 10 at 20 or 50 (pass = 3 or fewer); ties: see M-43; columns and layout of the table; `sql/kpi_03_seller_late_rate.sql`. (M-41 is kept for the shared views.)
- **M-43** Seller ranking ties (replaces M-42(b)): equal late rate and equal delivered orders share a place (`RANK`, no `seller_id` in the sort); the list can show more than 10 names; sort on the exact ratio, not the rounded one; tie seen at place 10 at minimum 30 (7 late of 34).
- **M-44** Late-orders list: late orders first, then late rate; equal on both share a place (as M-43).
- **M-45** ERD drawn at Step 9 as a Mermaid diagram in the README (9 core tables, keys, 7 foreign keys); Power BI relationship detection checked at Step 6.
- **M-46** The 23 orders delivered before the carrier hand-over stay in the seller KPI: 4 have one seller, 0 are late, 0 sit in a ranked seller, so they are ordinary on-time orders and no cell of the D-24 split holds them; at most 4 orders as a stated limit (`sql/29_early_delivered_check.sql`).
- **M-47** Check of the late orders of sellers under 30 orders (`sql/30_unranked_late_split.sql`): 2,333 unranked sellers hold 1,085 late orders, 342 of them seller late by day (31.5%) against 20.5% for the ranked sellers; the two rows add to 95,195 orders and 6,521 late.
- **M-48** Contribution list: a second query at the bottom of `sql/kpi_03_seller_late_rate.sql`, reading `sb`, ordered as in M-44, with a running share (named `ROWS` frame); test: the same 615 sellers and 5,436 late as the `kpi_03` check row; who is on the list is still open.
- **M-49** Seller-state lens: no by-seller-state table; SP sellers hold 70.90% of the one-seller orders and 76.72% of the late ones (late rate 7.41% against 5.48% for the other 21 states); reason: it adds nothing to the lever decisions; the README limit sentence is Claude's draft and needs my yes (`sql/31_seller_state_peek.sql`).
- **M-50** Contribution list, who is on it: built first on the 615 ranked sellers (option C); A or B decided after the numbers; pass rule: every top-N figure stated has N at most L, the ranked sellers with more than 29 late orders; denominator 6,534.
- **M-51** Contribution list: A, the 615 ranked sellers only (below 30 orders is too noisy, D-09; B can be added later); L = 33; top 10, 20 and 33 hold 15.60%, 24.47% and 31.33% of the late orders; the running share ends at 83.20, not 100 (stated limit); minor tier.
