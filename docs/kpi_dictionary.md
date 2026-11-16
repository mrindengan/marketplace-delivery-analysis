# KPI dictionary: late deliveries (Olist)

**Status: provisional.** *AI-drafted from D-06 to D-09 and minor decisions M-01 to M-09 (`docs/decisions.md`), 26 Oct 2026. Values updated on 5 Nov 2026 from the Step 5 SQL files on 6 Nov 2026 (K5, from `sql/kpi_03` and M-42) and on 13 Nov 2026 (K4 snapshot check and the flag on the last two months, from M-54 and M-55) and on 16 Nov 2026 (the conflicting-review counts and the K10 bound wording, from M-62); derived text, AI-drafted, adds nothing new.* K1 to K10 hold SQL values (K5 since 6 Nov 2026); the last two months of K4 are flagged insignificant (M-55, 13 Nov 2026).

## Base populations

| Name | Definition | Size | Source |
|---|---|---|---|
| Delivered orders | Orders with status `delivered` AND a delivered date (`order_delivered_customer_date`) | 96,470 | D-08; `sql/kpi_01` |
| Overdue undelivered orders | Orders with no delivered date whose promised date is before the snapshot (2018-10-17 17:30:18) | 2,961 | D-08; `sql/kpi_02` |
| Reviewed delivered orders | Delivered orders with a usable review: at least one review, and not a conflicting multi-review order | 95,635 (646 with no review and 189 with conflicting scores left out; `sql/kpi_05`; the 202 of M-06 counts every order, delivered or not, M-62) | M-05, M-06, M-08 |

Left out of every rate: the 6 canceled orders that have a delivered date (D-08).

## Summary

| ID | KPI | Grain | SQL file |
|---|---|---|---|
| K1 | Late order (flag) | order | `sql/kpi_01_late_orders.sql` |
| K2 | Late rate | order | `sql/kpi_01_late_orders.sql` |
| K3 | On-time rate | order | `sql/kpi_01_late_orders.sql` |
| K4 | G2: overdue undelivered share | order, by purchase month | `sql/kpi_02_overdue_g2.sql` |
| K5 | Seller late rate | seller | `sql/kpi_03_seller_late_rate.sql` |
| K6 | Delivery time | order | `sql/kpi_04_delivery_time.sql` |
| K7 | Average days late | order | `sql/kpi_04_delivery_time.sql` |
| K8 | Average review score | order | `sql/kpi_05_reviews.sql` |
| K9 | % of 1-2 star reviews | order | `sql/kpi_05_reviews.sql` |
| K10 | Late vs on-time review gap | order | `sql/kpi_05_reviews.sql` |

## K1 Late order (flag)
- **Rule:** late if the delivered day is after the promised day (`order_delivered_customer_date` vs `order_estimated_delivery_date`, compared as calendar dates). Delivery on the promised day is on time.
- **Grain:** one order. **Applies to:** delivered orders (96,470).
- **Exclusions:** orders with no delivered date (they are counted in K4); the 6 canceled orders with a delivered date.
- **Also reported:** the count under the exact-timestamp rule, next to the date-rule count.
- **Values (`sql/kpi_01`, 1 Nov):** 6,534 late on the 96,470; exact-timestamp rule 7,826 on the same base. The notebook's 6,535 and 7,827 were on the earlier 96,476 base.
- **Source:** D-07, D-08.

## K2 Late rate
- **Numerator:** K1 late orders. **Denominator:** delivered orders (96,470). **Exclusions:** as K1.
- **Read together with K4** for the same month. The two use different denominators; say so wherever both appear.
- **Value (`sql/kpi_01`, 1 Nov):** 6.77% (6,534 of 96,470).
- **Source:** D-07, D-08 (success metric: D-02).

## K3 On-time rate
- **Numerator:** delivered orders delivered on or before the promised day. **Denominator:** delivered orders (96,470). Equals 100% minus K2.
- **Source:** D-07, D-08.

## K4 G2: overdue undelivered share
- **Numerator:** overdue undelivered orders. **Denominator:** all orders. **Grouped by:** purchase month (M-01).
- **Snapshot:** 2018-10-17 17:30:18, the latest of the four event columns (purchase, approved, carrier hand-over, customer delivery). The promised date is left out because it points to the future. **Checked 13 Nov 2026 (M-54):** the purchase column sets it (the order has no other dates); the other three columns end on 3 Sept (approval), 11 Sept (carrier) and 17 Oct 13:22:46 (delivery), so no date-conflict order sets the snapshot.
- **Includes** every status, including the 8 orders with status `delivered` but no delivered date.
- **Warning rule:** if K2 falls while K4 rises in the same month, the improvement is not counted.
- **Last months (checked 13 Nov 2026, M-55):** September 2018 has 16 orders (15 overdue, 93.75%) and October 2018 has 4 (1 overdue, 25.00%), 20 in all. Both are flagged insignificant and kept in; reason (my reading, not confirmed by the data): they are the end of the snapshot, the records end there, and the number of orders is tiny. August 2018 (6,512 orders, 2.47%) is not flagged.
- **Value overall (`sql/kpi_02`, 1 Nov):** 2,961 of 99,441, about 2.98%. The overall value does not change with the flag (M-55).
- **Source:** D-08, M-01, M-54, M-55.

## K5 Seller late rate
- **Grain:** one seller. **Numerator:** the seller's K1 late orders. **Denominator:** the seller's delivered orders, counting **single-seller orders only** (D-06).
- **Ranked only with at least 30 such orders** (D-09). Smaller sellers still count in K2 and in the region and category results.
- **Values (`sql/kpi_03`, run 6 Nov):** 615 sellers ranked at 30, holding 79,176 delivered single-seller orders and 5,436 late orders, which is 83.2% of the 6,534 late orders. The per-seller shares add to about 83%, not 100%, because sellers under 30 orders and multi-seller orders are not ranked (M-42(c)). Equal rate and equal orders share a place (M-43); every rate is shown with its order count and late-order count (D-27).
- **Seller-late split (D-24, M-38 to M-40):** a late single-seller order is split into "seller late" (carrier hand-over day after the deadline day; the exact-time count is shown beside it) and "late after hand-over" (a stage, not a fault); an order with no carrier date is "cannot split". Of the 6,521 late single-seller orders, 1,459 (22.4%) are seller late by calendar day and 1,812 (27.8%) by exact time (`sql/22`). The 126 orders with an odd deadline stay in and are stated as a limit (M-40). Values per seller are the scoreboard in `sql/kpi_03`. Over the 5,436 late orders of the ranked sellers: 1,117 (20.5%) are seller late by calendar day, 1,420 (26.1%) by exact time, 4,319 (79.5%) late after hand-over and 0 cannot be split (the one late order with no carrier date belongs to a seller under 30 orders). The 4 single-seller orders delivered before the carrier hand-over stay in as on-time orders (M-46).
- **Step 5 test:** reconsider 30 if more than 3 of the top-10 sellers change at thresholds 20 or 50. **Result (D-27):** the late-rate top 10 fails the stability test at 30 (5 of 11 at 20) and at 50 (4 of 10 at 40), so there is no gain from 50 and 30 stays.
- **Source:** D-06, D-07, D-08, D-09.

## K6 Delivery time
- **Measure:** median calendar days from purchase day to delivered day. **Grain:** one order. **Population:** delivered orders (96,470).
- **Why the median:** it answers "how long does a typical order take?"; the distribution is right-skewed (median 10, mean 12.5, 99th percentile 46, max 210).
- **Watched next to K2,** because K2 alone can improve by lengthening the promise (D-02).
- **Value (`sql/kpi_04`, 3 Nov):** 10 days.
- **Source:** D-02, M-03, M-09.

## K7 Average days late
- **Measure:** mean calendar days late (delivered day minus promised day). **Grain:** one order. **Population:** K1 late orders only.
- **Why the mean:** it shows the total severity of lateness the operation produces, next to K2's frequency. It measures severity, not cause.
- **Values (`sql/kpi_04`, 3 Nov):** mean 10.62 days, median 7, on 6,534 late orders.
- **Source:** M-04.

## K8 Average review score
- **Measure:** mean of the order-level review score (1 to 5). **Grain:** one order. **Population:** reviewed delivered orders.
- **Order-level score:** the order's score if all its reviews give the same score; orders whose reviews differ in any way are left out (202 orders in all, 189 of them delivered; M-62).
- **Exclusions:** delivered orders with no review (646, about 0.67%); conflicting multi-review orders.
- **Value (`sql/kpi_05`, 3 Nov):** 4.158 on 95,635 orders.
- **Source:** M-05, M-06, M-08.

## K9 % of 1-2 star reviews
- **Numerator:** reviewed delivered orders with an order-level score of 1 or 2. **Denominator:** reviewed delivered orders. **Exclusions:** as K8.
- **Value (`sql/kpi_05`, 3 Nov):** 12.77%.
- **Source:** M-05, M-06, M-08.

## K10 Late vs on-time review gap
- **Measure:** mean K8 score of on-time orders minus mean K8 score of late orders. A positive number means late orders score lower (M-07).
- **Population:** reviewed delivered orders, split by K1.
- **Association, not cause:** the gap shows how scores relate to lateness. It does not show that lateness caused them (brief, D-04).
- **Value (`sql/kpi_05`, 3 Nov):** 2.021. Two ways (D-13, second query in `sql/kpi_05`): late orders reviewed while waiting 1.839, late orders reviewed after arrival 3.529, on time 4.292; the gap with late orders reviewed after arrival is 0.763.
- **Source:** D-07, M-05 to M-08.

### What the review score cannot tell (applies to K8 to K10)
The score shows how dissatisfaction relates to lateness, not why a customer was unhappy. Review text was not analysed (D-04), and other factors such as the product or category also affect scores. This limit also goes in the README Limitations section (Step 9). Effect bounds of the conflicting-review rule: under 0.01 stars on K8; for K10, an earlier worst case of about 0.12 stars on the late group, stated as 'only if all 202 orders were late' (how it was computed is not recorded and it was not recomputed). Of the 189 delivered conflicting orders only 13 are late and 176 on time (`sql/37`, M-62), so 0.12 is a loose upper bound.

## Resolved since Step 2 (updated 6 Nov 2026)
- **Breakdowns by region:** by customer state (D-21, D-22, `sql/17`); by straight-line distance between seller and customer (D-15 to D-20, M-33).
- **Breakdowns by category:** an order counts in every category it contains (D-23, M-35 to M-37, `sql/20`); products with no category form the group "Uncategorised" (D-14).
- **Step 4 flags:** the 1 order delivered on its purchase day is kept (M-23); reviews written before delivery are kept and K10 is reported two ways (D-13).
- **Seller scoreboard (K5):** shared views `core.v_delivered` and `core.v_one_seller` (M-41); the 23 orders delivered before the carrier hand-over stay in (M-46); the table is `sql/kpi_03` (M-42, M-43).
- **`shipping_limit_date`:** the seller-late split is defined in D-24 (see K5); no rule is needed for multi-item orders (M-39); odd deadlines stay as a limit (M-40).
- **The 814 review rows that share a `review_id`:** one customer's review on several of that customer's orders, with the same score; kept (M-27).
