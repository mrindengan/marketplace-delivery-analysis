# Data quality log

AI-drafted from D-12 to D-14 and M-23 to M-27 (derived text, adds no new claim); updated on 5 Nov 2026 from D-24 and M-38 to M-40 and `sql/21` to `sql/23` and on 6 Nov 2026 from M-46 and `sql/29` (derived text). Source: psql queries on the `core` tables, typed 2026-10-30 and 2026-10-31 and saved in `sql/06_data_quality_checks.sql`. Each entry has the issue, the count, the decision and the KPI impact. The decisions are in `docs/decisions.md`.

| Issue | Count | Decision | KPI impact |
|---|---|---|---|
| Delivered to the customer before the carrier hand-over (gap 00:23:18 to 16 days 02:18:29) | 23 of 99,441 orders, all `delivered` | Keep all orders; one flag for this date pair; a KPI that uses these two columns excludes only the flagged orders; a missing date is not a conflict (D-12) | No KPI K1 to K10 uses the carrier date. The seller-late split (D-24) does. Checked on 6 Nov (M-46, `sql/29`): 4 of the 23 have one seller, none is late and none sits in a ranked seller, so none falls in the split; they stay in the seller counts as on-time orders (at most 4 orders, a stated limit). |
| Carrier hand-over before approval (gap 00:00:21 to 171 days 05:15:22) | 1,359 orders (1,350 `delivered`, 9 `shipped`) | Same rule, with its own flag for this date pair (D-12) | No KPI K1 to K10 uses the approval date. The K4 snapshot takes the latest of the four event columns. Checked 13 Nov 2026 (M-54): the purchase column sets the snapshot, so none of these orders sets it (AI-drafted from M-54). |
| Approval before purchase | 0 | Nothing to decide | None |
| Delivered to the customer before purchase | 0 | Nothing to decide | None |
| Delivered on the purchase day (gap 12:48:07) | 1 of 96,470 delivered orders | Keep and log (M-23) | None visible; K6 median is 10 days |
| `review_creation_date` with a time of day | 85 values | Compare calendar days with `::date`, as in D-07 (D-13) | None visible |
| Review written before the delivery day | 5,126 review rows (5,100 orders), 5.3% of 96,353; 4,777 of them on late orders | Keep all reviews; show both groups of late-order reviews; K10 two ways (D-13) | K8 to K10: the gap is about 2.0 stars with all late orders and about 0.8 without the early reviews (rough, raw review rows) |
| Late order with an early and a later review | 4 orders (2 with different scores, 2 with the same score) | The 2 with different scores are left out by M-06; the 2 with the same score count as "reviewed while waiting" (M-24) | None visible |
| Delivered order with no payment row | 1 of 99,441 orders | Keep and log (M-25) | None; no KPI K1 to K10 uses payments. A later payment-based number would miss this order. |
| Zero freight on an item (also checked: negative or zero price, negative freight, missing values: 0 each) | 383 of 112,650 item rows (0.34%) | Keep and log (M-26); free shipping is plausible, not verified | None; no KPI K1 to K10 uses price or freight. A later price-based number would need a rule. |
| `shipping_limit_date` missing, or before the purchase | 0 of 112,650 items | Nothing to decide | None |
| Items in one order with different `shipping_limit_date` | 336 of 9,803 multi-item orders (3.4%), all with several sellers (`sql/21`) | No rule needed: K5 already leaves multi-seller orders out (M-39) | None |
| `shipping_limit_date` before the approval date | 127 items; 112 orders among the 95,195 delivered one-seller orders (`sql/23`, `sql/22`) | Keep; stated as a limit (M-40) | Seller-late split: 12 of the 112 count as seller late, 100 as on time on both rules |
| `shipping_limit_date` more than 46 days after the approval | 14 orders among the 95,195; largest gap 1,051 days (1,056 over all items) | Keep; stated as a limit (M-40) | All 14 are on time on both rules; a deadline that far away cannot make a seller late |
| Deadline clock time equal to the approval clock time | 88,718 of 112,635 items (78.8%) | Not an error; the reason the calendar day leads in the split (D-24) | Limit: about a fifth of deadline hours come from somewhere unknown |
| Items whose order has no approval date | 15 of 112,650 items (`sql/23`) | Nothing decided; no KPI uses the approval date | None found |
| Delivered order with no carrier date | 1 of 96,470 delivered orders | No journey time (M-32); "cannot split" in the seller-late split (D-24) | 1 late order is not split |
| `review_id` shared by several orders | 789 IDs on 1,603 rows (814 extra rows); same score on every row; all belong to one person | Keep all rows (M-27); each order keeps its own review row (M-15, M-06) | Negligible for K8 to K10 |
| Products with no category (they also have no name length, description length or photos) | 610 of 32,951 products, all sold; 1,603 of 112,650 order items (1.4%) in 1,451 orders | Show them as one extra group, "Uncategorised", with its size next to it (D-14) | None in K1 to K10; affects the Step 5 category breakdown |

The two problem groups do not overlap: 1,382 orders in total, 1.4% of 99,441 (D-12).
