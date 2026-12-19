# Late deliveries, unhappy customers (Olist)

*Work in progress: Steps 1 to 8 done (the Power BI dashboard is built and checked against SQL, the what-if is sized on page 3, and the 1-page memo is below); findings come at Step 9.*

## Memo: where to act first on late deliveries

<!-- AI-drafted from D-35, D-33 and M-170 (derived text), 19 Dec 2026 -->
**For:** Head of Operations. **Decision:** which lever to fund first next quarter.

**Situation.** 6,534 of 96,470 delivered orders (6.77%) arrived after the promised date (`sql/kpi_01_late_orders.sql`). We have no benchmark to call that rate good or bad.

**Problem and evidence.** Late orders concentrate in a few sellers, but mostly go late after those sellers ship on time.

| Headline number | Weak spot | Source |
|---|---|---|
| **62.42%** of late orders get 1-2 stars, against **9.23%** of on-time orders | Scored orders only (95,635 of 96,470). 74% of the late ones were reviewed before arrival; among those reviewed after arrival it is 25.08% | `sql/50_step7_checks.sql`, query 2 |
| The top **33 sellers** hold **31.33%** of late orders | They also ship 25.64% of delivered orders, so part of this is size | `sql/kpi_03_seller_late_rate.sql`, `sql/55_top33_order_share.sql` |
| **82%** of those sellers' late orders went late after an on-time hand-over | The data has no carrier column, so it cannot say why | `sql/51_step7_whatif.sql`, query 1 (the rest of 17.9%) |

**Recommendation.** Sellers first, then product categories, then customer states. If every group above its lever's median late rate came down to it, late orders would fall by about 1,705 (sellers), 771 (categories) or 632 (states) (`sql/51_step7_whatif.sql`, query 2). The seller figure covers the 615 sellers with at least 30 orders; 2,333 smaller ones are left out (`sql/54_step8_parked_checks.sql`, query 1). The three overlap, so they cannot be added. The order holds under a stricter benchmark, but the sellers' lead over categories narrows from about 2.2 to 1.4 times (`sql/53_lever_benchmark_check.sql`).

No single lever fixes lateness. Bringing the top 33 sellers down to the median removes about 692 late orders, one in ten, and takes the late rate from 6.77% to 6.06% (`sql/51_step7_whatif.sql`, query 1). That is a small change, and a scenario, not a forecast.

**Next step.** Spend each lever's first money on finding the cause and a measured pilot, not a full rollout.
1. **Sellers:** set a hand-over deadline rule for all, and look at what happens after the hand-over with the top 33. Compare both before and after with similar sellers outside the pilot.
2. **Categories:** start with the 37 above the median (`sql/51_step7_whatif.sql`, query 2). Write the handling-time rule once the cause is known, and watch delivery time too.
3. **States:** pull carrier data for the 13 above the median (`sql/54_step8_parked_checks.sql`, query 2), and test a change in the worst ones.

Run them in parallel if there are people to do it; otherwise keep this order.

**Read this as association, not cause.**

## Data load and reconciliation

<!-- AI-drafted from M-10 to M-18, D-10 and my own psql outputs (2026-10-29) -->

### How the database is built
The 9 source CSVs (placed in `data/raw/`) are loaded into PostgreSQL in two layers:
- **`raw`**: an exact copy of each CSV. Every column is text, so nothing can fail on load. Loaded with `\copy` from psql, one line per table (`sql/02_load_raw.sql`).
- **`core`**: the same data with proper types, primary keys and foreign keys (`sql/04_core_tables.sql`). Ids and zip prefixes stay text, timestamps are timestamps, counters are integers, money is `numeric(10,2)` and coordinates are `numeric`.

Run order, from psql in the project folder: `sql/01_raw_ddl.sql`, `sql/02_load_raw.sql`, `sql/04_core_tables.sql`, `sql/05_reconcile_counts.sql`. `sql/03_check_raw_before_cast.sql` holds the checks I ran on `raw` before casting. Every file can be re-run safely (`DROP TABLE IF EXISTS`, `TRUNCATE`, `CASCADE`).

### Terms used in this section
- **Raw and core:** two layers of the same data. `raw` is an exact text copy of the CSV. `core` is the cleaned version with proper types and rules.
- **Cast:** converting a value from one type to another, for example the text `'2018-10-17'` into a real timestamp. I cast only the columns that change type; ids and zip prefixes stay text.
- **NULL versus empty text:** NULL means "no value". Empty text (`''`) is a value that happens to be blank. A blank cell in a CSV loads as NULL here. The difference matters because an empty `''` makes a cast to a number fail, while a NULL passes through.
- **Primary key:** the column, or pair of columns, that identifies each row exactly once, for example `order_id` in `orders`. It can't repeat and can't be missing.
- **Key test:** counting rows against distinct key values (and missing ones) on `raw` before a primary key is added. If the numbers are equal and nothing is missing, the key is valid.
- **Foreign key:** a rule that every value in a child column must exist in a parent table's key. Example: every `order_id` in `payments` must exist in `orders`. The database rejects a row that breaks the rule. NULLs are ignored by the rule.
- **Orphan:** a child row that points to a parent that doesn't exist, such as an order item whose `product_id` is not in `products`. I counted orphans before adding each foreign key, because an orphan would make the foreign key fail.
- **Gap (translation):** a category name that appears in `products` but has no row in the translation table. Not the same as an orphan check on a key, but found the same way.
- **Double counting:** counting the same thing twice because a join multiplied the rows. Example: joining `payments` to `orders` gives several rows for an order that has several payments.
- **Reconciliation:** comparing counts at each stage (CSV, `raw`, `core`) to prove that no rows were lost or added by accident.
- **Re-runnable:** a file that can run again without errors or duplicated rows. `DROP TABLE IF EXISTS` removes a table if it exists, `TRUNCATE` empties a table but keeps it, and `CASCADE` also removes what depends on it, such as foreign keys.

### Reconciliation
Counts at three points: the source CSV (PowerShell `Import-Csv`), `raw` (psql `\copy`) and `core` (`sql/05_reconcile_counts.sql`).

| Table | Key | CSV rows | Raw rows | Core rows | Note |
|---|---|---|---|---|---|
| orders | `order_id` | 99,441 | 99,441 | 99,441 | 2,965 delivered dates are NULL and stay NULL |
| order_items | `order_id` + `order_item_id` | 112,650 | 112,650 | 112,650 | one row per item |
| customers | `customer_id` | 99,441 | 99,441 | 99,441 | 96,096 distinct `customer_unique_id` (real people) |
| sellers | `seller_id` | 3,095 | 3,095 | 3,095 | |
| reviews | `review_id` + `order_id` | 99,224 | 99,224 | 99,224 | 814 rows share a `review_id` |
| products | `product_id` | 32,951 | 32,951 | 32,951 | 610 products have no category |
| category_translation | `product_category_name` | 71 | 71 | 73 | core = 71 from the file + 2 added by me (D-10) |
| payments | `order_id` + `payment_sequential` | 103,886 | 103,886 | 103,886 | 99,440 distinct orders, so several payments per order |
| geolocation | none | 1,000,163 | 1,000,163 | 1,000,163 | 19,015 distinct zip prefixes, so the prefix repeats |

Rejected rows: 0. Every CSV row loaded into `raw`, and every `raw` row into `core`. The only difference is the 2 translation rows added by hand.

### Power BI against SQL (Step 6)
<!-- AI-drafted from M-116, M-117 update, D-32 and the 10 and 17 Dec 2026 runs (derived text) -->
The dashboard's KPIs and the row count of every imported table, compared with SQL over the whole period. SQL values from the files named; Power BI values from one DAX query in DAX query view (no slicer), run 10 Dec 2026 (the K9 rows 17 Dec 2026) and saved in the project as [`powerbi/olist_delivery.SemanticModel/DAXQueries/Step 6 reconciliation.dax`](<powerbi/olist_delivery.SemanticModel/DAXQueries/Step 6 reconciliation.dax>). The page controls (slicer, clicks, sorting) are tested separately in [`docs/pbi_test_table.md`](docs/pbi_test_table.md) (19 rows, all match or explained).

| KPI or table | SQL value | SQL source | Power BI value | Match |
|---|---|---|---|---|
| K2 late rate | 6,534 of 96,470 = 6.77% | `sql/kpi_01_late_orders.sql` | 6,534 of 96,470 = 6.77% | yes |
| K4 overdue rate | 2,961 of 99,441 = 2.98% | `sql/kpi_02_overdue_g2.sql` (month rows added up) | 2,961 of 99,441 = 2.98% | yes |
| K5 seller late rate (615 ranked sellers) | 5,436 of 79,176 = 6.87% | `sql/kpi_03_seller_late_rate.sql` | 5,436 of 79,176 = 6.87% | yes |
| K6 delivery time (median days) | 10 | `sql/kpi_04_delivery_time.sql` | 10.0 | yes |
| K9 share of 1-2 star reviews (scored delivered orders) | 12.77% of 95,635 | `sql/kpi_05_reviews.sql` | 12,216 of 95,635 = 12.77% | yes |
| `Orders` rows | 99,441 | `sql/49_pbi_row_counts.sql` | 99,441 | yes |
| `State` rows | 27 | `sql/49_pbi_row_counts.sql` | 27 | yes |
| `Order categories` rows | 97,268 | `sql/49_pbi_row_counts.sql` | 97,268 | yes |
| `Category` rows | 74 | `sql/49_pbi_row_counts.sql` | 74 | yes |
| `Seller` rows | 2,948 | `sql/49_pbi_row_counts.sql` | 2,948 | yes |
| `Date` range (built in Power BI) | 2016-09-01 to 2018-10-31, 791 days | `sql/49_pbi_row_counts.sql` Query 2 | 2016-09-01 to 2018-10-31, 791 days | yes |

K9 is the review KPI the Step 7 what-if uses (D-32); its row was added at Step 7 (M-116).

### Foreign keys (7)
`order_items.order_id` to `orders`; `order_items.seller_id` to `sellers`; `order_items.product_id` to `products`; `orders.customer_id` to `customers`; `reviews.order_id` to `orders`; `payments.order_id` to `orders`; `products.product_category_name` to `category_translation`. A foreign key ignores NULLs, so the 610 products with no category do not break the last one. Geolocation has no key and no foreign key, because a repeated prefix can neither identify a row nor be a parent.

### Checks run before deciding
- **Keys:** each candidate key was tested on `raw` before the primary key was added (rows versus distinct values, plus missing values). All passed except geolocation, which has no key.
- **NULL versus empty text,** before every cast. Products: 610 NULL in category, name length, description length and photos, and 2 NULL in weight and the three dimensions, with 0 empty text. Payments, and geolocation lat and lng: 0 NULL, 0 empty.
- **Orphans,** before each foreign key. `order_items.product_id`: 0 orphans and 0 NULL. `payments.order_id`: 0 orphans.
- **Translation gaps:** 2 category names in products had no translation (13 products, 24 order lines, 22 orders, about 0.02% of lines). The 71 English labels are all distinct.
- **Double counting:** joining `order_items` to `products` and `category_translation` still returns 112,650 rows.

### The 2 translations added by hand (D-10)
`portateis_cozinha_e_preparadores_de_alimentos` became `food_prep_and_small_kitchen_appliances`, and `pc_gamer` stays `pc_gamer`. They are not from the source data. I wrote the first label from its meaning, using Google Translate and an AI cross-check, with no dictionary. They sit in `core` only, through their own labeled `INSERT`; `raw` stays an exact copy of the CSV.

### Known limits (updated after Steps 4 to 6)
<!-- AI-drafted from M-21, M-25, M-27, D-16 and M-28 (derived text), 5 Nov 2026 -->
- 814 review rows share a `review_id`: 789 review IDs, each one customer's review attached to several of that customer's orders, with the same score on every row. All rows are kept (M-27).
- One order has no payment row (99,441 orders, 99,440 with payments). It is kept and logged; no KPI uses payments (M-25).
- `order_items.product_id` now has a NOT NULL rule (M-21).
- Geolocation stays as loaded in `core`. For the distance analysis each zip prefix is placed at the median of its points, in views defined in `sql/07_geo_prefix.sql` (D-16, M-28).

<!-- AI-drafted from D-06, D-08, D-15 to D-18, M-05, M-06, M-62, M-89, M-90, M-103, M-108 and M-113 (derived text; the M-91 flag backlog, M-105), 7 Dec 2026 -->
- Seller numbers (K5 and the seller list) use the 95,195 delivered orders that have one seller. The 1,275 delivered orders with several sellers (1.32%) are left out of them and kept in every other number (D-06).
- The distance analysis covers 94,496 of the 96,470 delivered orders. 1,974 (2.05%) are left out: 1,275 with several sellers, 698 whose zip prefix is weak or has no location (159 of them in DF, where 8.32% of orders are left out) and 1 with an impossible distance (D-15 to D-18).
- Review numbers (K8 to K10) use 95,635 delivered orders: 646 with no review and 189 whose reviews give different scores are left out (M-05, M-06, M-62).
- The 6 canceled orders that have a delivered date are left out of every rate (D-08).
- Overdue orders cannot be split by seller or category: 771 of the 2,961 have no items (M-89, M-113).
- The monthly lines on page 1 show Jan 2017 to Aug 2018. 2016 (329 orders, 57 overdue, 3 late) and Sep-Oct 2018 (20 orders, 16 overdue) are counted in the cards but not drawn (M-90, M-103).
<!-- AI-drafted from M-140 and the run it records (derived text), 9 Dec 2026 -->
- On page 2, places and categories with fewer than 100 delivered orders are shown and flagged with a grey Delivered cell, not left out of the tables: 3 of 27 states (188 orders, 10 late) and 22 of 74 categories (837 orders, 46 late) over the whole period. The test follows the Date slicer, so a one-month view flags more (Mar 2018: 16 of 27 states and 47 of 67 categories). A rate on so few orders is less reliable, so these rows are shown and flagged, not considered when places are compared; a small place can still show a red late rate, and the grey cell beside it is the caution (D-21, M-37, M-140, M-91).
