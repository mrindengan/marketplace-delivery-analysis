# Decisions

Date: 2026-10-17

Entries D-01 to D-05 were compiled by AI from my words in chat on 2026-10-19. I read them, confirmed the items marked as Claude's proposals, and saved them here.

## D-01 Levers: fund all three in priority order (option B)
Status: provisional, decided before any analysis.
Claim: Fund all three levers in priority order. The analysis shows which lever is the biggest contributor; funding goes there first, then the second, then the third, as far as the budget allows. Budget size is not the analysis's problem.
Options rejected: A (top 2 only), because lever 3 gets nothing if the top 2 turn out wrong.
Objections and my answers:
- Hedging: I never stop hedging while a lever still contributes; hence we need the data.
- No cost data: the analysis can say what contributes and where to prioritize, but cannot prove a lever would work or improve.
- Overlap: a late order is counted under every cause that applies.
I would change my mind if: the three levers contribute about equally, so the order carries no information.
Verdict: holds (Claude), 2026-10-19.

## D-02 Success metric: late rate
Status: provisional.
Claim: The success metric is late rate (denominator defined in Step 2).
Reason: late rate is something the company can improve. Reviews depend on things unrelated to delivery, such as mood and product quality.
Options rejected: review score.
Objection: late rate can be gamed by changing the promised date. My answer: also watch delivery time (purchase to delivery), which does not depend on the promised date.
I would change my mind if: late rate improves while delivery time does not.
Verdict: holds (Claude), 2026-10-19.

## D-03 No promised target
Status: provisional.
Claim: The analysis succeeds if it tells which lever is the pain point. It promises no number. The insights include a labelled scenario estimate, not a forecast.
Reason: there is no after-fix data to benchmark a target against.
I would change my mind if: I had after-fix data to benchmark against.
Verdict: holds (Claude), 2026-10-19.

## D-04 Out of scope
Status: provisional.
1. No carrier identity (no carrier column).
2. No cost data; budget size is not the analysis's problem.
3. No forecast, prediction or causal claim; the Step 7 scenario is labelled as a scenario.
4. No sentiment analysis of reviews: not needed to link lateness to scores, the text is Portuguese, and it costs time.
5. Findings are about Brazil, 2016-2018. The analysis is a reference for Indonesian marketplace settings (what to measure, which questions to ask); Indonesian numbers must be measured separately.
I would change my mind if: n/a (list of limits).
Verdict: holds (Claude), 2026-10-19.

## D-05 Persona and decision frame
Set by 02-p1 Step 1: Head of Operations at a marketplace, deciding which levers to fund next quarter.

Entries D-06 to D-09 were compiled by AI from my words in chat (20 to 26 Oct 2026). Claude's proposals are marked in each entry.

## D-06 Multi-seller orders in seller KPIs: option C
Status: provisional. Date: 2026-10-26. Compiled by AI from my words.
Claim: Orders with more than one seller are left out of seller-level KPIs. Region and category KPIs keep them; the 1.3% difference is noted.
Evidence (notebooks/eda_kpi_checks.ipynb, checks 5, 5b, 6): 1,278 multi-seller orders (1.30% of the 98,666 orders in order_items); 13 of 6,535 late orders; at threshold 30, 615 sellers ranked under C vs 627 with all orders; order coverage 83.2% vs 83.5%.
Reason: C never wrongly blames a seller for another seller's delay. Wrongly blaming sellers is bad service (like choosing precision over recall).
Options rejected: A (late for every seller in the order): can blame a seller for another seller's delay. B (split 1/n): hard to explain.
Objections and my answers:
- Revisit check: are 12 fewer ranked sellers "many"? No: about 2% of 627, and coverage moves only from 83.5% to 83.2%. C stands.
- Consistency across levers: C applies to seller KPIs only, so it does not affect other questions.
I would change my mind if: many sellers fell under the threshold because of C (checked in check 6: not the case).
Verdict: holds (Claude), 2026-10-26.

## D-07 What counts as "late"
Status: provisional. Date: 2026-10-26. Compiled by AI from my words.
Claim: An order is late if its delivered day is after its promised day (order_delivered_customer_date vs order_estimated_delivery_date, compared as calendar dates). Delivery on the promised day is on time. Applies only to orders with a delivered date (see D-08).
Evidence: check 3: every promised timestamp is 00:00:00, so the promise is a date. Check 4: 1,292 orders delivered on the promised day; 6,535 late by date vs 7,827 by exact timestamp.
Reason: "As a customer I don't care if it arrives at midnight as long as it's the same day as the promised date, and it's fair."
Options rejected: exact timestamps, because they call every same-day delivery late.
Objection: the rule cuts late orders by 1,292 (16.5%); did I make the numbers look better? My answer: the reason above, and I report the raw-rule count (7,827) next to 6,535, to be responsible with the decision.
I would change my mind if: the promise had an hour, not only a date (check 3: it does not).
Verdict: holds (Claude), 2026-10-26.

## D-08 Late-rate denominator: option D with guard G2
Status: provisional. Date: 2026-10-26. Compiled by AI from my words.
Claim: Late rate = late orders (D-07) / orders with status delivered AND a delivered date (96,470). Reported next to it, per month: G2 = overdue undelivered orders / all orders. Overdue undelivered = no delivered date, and promised date before the snapshot.
Snapshot: 2018-10-17 17:30:18, the latest of the four event columns (purchase, approved, carrier hand-over, customer delivery); the promised date is left out because it points to the future. Claude's method; I confirmed it: the data is historical, so comparing with "now" would leave a gap of years.
Evidence (checks 1, 2a-2c): 2,965 orders with no delivered date; 2,961 overdue at the snapshot (shipped 1,107; canceled 615; unavailable 609; never shipped 622; delivered status but no date 8), about 45% of the 6,535 late count.
Exclusions: 6 canceled orders with a delivered date are left out of the rate and noted (Claude's default; I said yes). The 8 delivered-without-date orders are in the overdue count.
Options rejected: A alone: hides the overdue orders. B (count them as late): the outcome is unknown (wrong address, unreachable recipient or refused delivery are possible; there is no reason field), so it would guess a cause. C (all orders): canceled, unavailable and never-shipped orders never went through delivery, so they cannot be late; including them mixes up the metric. G1 (count): biased by monthly volume. G3 (combined "broken promises" rate): mixes two problems and is hard to compare.
Objections and my answers:
- Gaming: "If in a month the late rate improves, it doesn't mean operations improved: if the late % goes down but the overdue undelivered % goes up, it doesn't solve the problem, hence G2 monitors this."
- Why not count the 1,107 shipped as late: their outcome is unknown (see above).
Step 5 to-do: the last 1-2 months before the snapshot may show a falsely low G2 (orders not yet due); mark them incomplete. Recount the late orders on the 96,470 (it may be up to 6 below 6,535).
I would change my mind if: more tables or data explained why orders were canceled, not delivered or stuck (for example a reason or status history).
Verdict: holds (Claude), 2026-10-26.

## D-09 Seller minimum-order threshold: 30
Status: provisional. Date: 2026-10-26. Compiled by AI from my words.
Claim: A seller gets a ranked late rate only with at least 30 delivered orders (counted after D-06).
Evidence (check 6, option C): at 30, 615 sellers, 83.2% of orders, 83.3% of late orders. One order moves a 30-order seller's rate by 3.3 points, against a 6.8% average.
Reason: 30 protects rate reliability while covering about 83% of orders, and keeps one order's effect small. My noise range (2 to 3.3 points, so 30 to 50 orders) and my coverage range (83.2% to 87.5%, so 20 to 30 orders) overlap only at 30. The other 16.7% of late orders get no seller rank but still count in the overall rate and in the region and category levers.
Options rejected (from my ranges): 20 (one order moves the rate by 5 points); 50 (75% coverage).
Objection: is 30 just the textbook number? Picked from the data; the match is a coincidence.
I would change my mind if: more than 3 of the top-10 sellers change at threshold 20 or 50 (test in Step 5).
Verdict: holds (Claude), 2026-10-26.

## D-10 Untranslated product categories: add the 2 missing translations by hand (option B)
Status: provisional. Date: 2026-10-29. Compiled by AI from my words. Claude's proposals are marked.
Claim: The 2 category names in `core.products` that have no row in `core.category_translation` get an English label added by hand in `core.category_translation`. `raw.category_translation` stays an exact copy of the CSV (71 rows); the 2 rows go into `core` through their own labeled `INSERT` in `sql/04_core_tables.sql`. (Raw untouched: Claude's proposal; I said yes.)
Reason (my words): B is the safest choice in this situation: only 2 rows are missing, it is only a category translation, and filling them by hand is more efficient, more accurate and takes a few minutes.
Labels:
- `portateis_cozinha_e_preparadores_de_alimentos` becomes `food_prep_and_small_kitchen_appliances` (my wording; the lowercase-with-underscores format is Claude's proposal, I said yes).
- `pc_gamer` stays `pc_gamer` (an English word used as-is).
Sources for the labels: Google Translate, then an AI cross-check. The exact outputs were not recorded. No dictionary: dictionaries translate word by word and do not give the context. I wrote the first label from the meaning because Google Translate is not accurate for contextual translations. Claude suggested `small_appliances_kitchen_and_food_preparers` as its own view; I kept my wording.
How I checked before deciding (all in psql or PowerShell on 2026-10-29, in this order; the SQL files are named where they exist):
1. Load count: `(Import-Csv ...).Count` gave 71; psql printed `COPY 71`. Equal, so the load is complete.
2. Key test on raw (query 7 in `sql/03_check_raw_before_cast.sql`): 71 rows, 71 distinct `product_category_name`, 0 missing. The key is safe, so the primary key was added in `core` (`INSERT 0 71`).
3. Count check (`sql/05_reconcile_counts.sql`): 7 tables, raw equals core on every row.
4. Gap query (typed in psql): `core.products` LEFT JOIN `core.category_translation`, keep products whose translation is NULL, exclude NULL categories (the 610 are products with no label, not gaps), GROUP BY name. Result: 2 names, `portateis_cozinha_e_preparadores_de_alimentos` (10 products) and `pc_gamer` (3 products), 13 of 32,951 products. This is why the foreign key could not be added as things stood, and why a decision was needed.
5. English-label check: 71 rows, 71 distinct `product_category_name_english`. No two names share a label, so grouping by English cannot merge categories.
6. Sizing query (`core.order_items` LEFT JOIN products LEFT JOIN `category_translation`, with FILTER counts): 112,650 item rows, which equals the `order_items` count, so no join multiplied rows (double-count check passed); 24 untranslated lines (0.02% of 112,650); 22 distinct orders. This showed the gap is tiny, which supports a hand fix.
7. Claude's read-only check of the CSV, which I used: "portateis" is translated as "small_appliances" in 2 existing rows (`eletroportateis`, `portateis_casa_forno_e_cafe`), and 7 rows keep an English word unchanged (`audio`, `pet_shop`, `cool_stuff`, `market_place`, `la_cuisine`, `dvds_blu_ray`, `consoles_games`). This is why `pc_gamer` stays as it is, and why I compared my long label against the table's style.
8. After the fix (the labeled `INSERT ... VALUES` for the 2 rows and the products foreign key, both in `sql/04_core_tables.sql`): the file re-ran with no error (`INSERT 0 71`, `INSERT 0 2`, 7 `ALTER TABLE`). `sql/05_reconcile_counts.sql` shows `category_translation` at 71 in raw and 73 in core (71 from the file + 2 added by me). The gap query now returns 0 rows. Status: implemented, still provisional.
Options rejected (my words): A (fall back to the Portuguese name): fine and traceable, but hard for an English-speaking shareholder. C (one "untranslated" bucket): merges categories and makes grouping and translation confusing. D (leave the 24 lines out): I should not remove data for no reason (same logic as M-06).
Objections and my answers:
- Accuracy of the two labels (blocking): answered by the sources above and by check 7. The labels are provisional until I am sure of the long one.
- Change-my-mind condition (blocking): my first answer was vague; the one below is checkable.
- Marking the hand-made rows (optional): documented in the README, in this file and in the reconciliation row, which reads "71 from the file + 2 added by me = 73" (the places are Claude's wording; I said yes).
Foreign key: `products.product_category_name` will reference `category_translation.product_category_name`, added after the 2 rows are in (Claude's default; I said yes). NULL categories (610) are ignored by a foreign key.
README: the AI-use statement must say that an AI tool cross-checked the two labels.
I would change my mind if: the sources disagree on a name and I can't settle it. (Claude's wording; I said yes.)
Verdict: holds (Claude), 2026-10-29.

## D-11 Scope: no P1-lite, sprint to finish P1 with all 9 tables
Status: provisional. Date: 2026-10-29. Compiled by AI from my words. Claude's proposals are marked.
Claim: I am not switching to P1-lite. I will sprint to finish P1 with all 9 tables, aiming for Sun 15 Nov or earlier (the plan's hard stop stands). I set no trigger date, because I want to deliver quality.
Evidence (my words): my day is job applications in the morning, project work from after lunch until dinner, and again after dinner until sleep. The only thing that slows me is usage limits; then I do DataCamp (I finished the Introduction to Power BI course on 28 Oct) or SQL drills (I have researched a platform but not started). Why the delay: I started late, but my pace is good.
Claude's estimate (not mine): about 49 plan-hours remain (Step 3 finish plus Steps 4 to 9 without the deck), against 13 to 16 project hours a week in the plan. I did not give my own hours figure.
Options rejected: P1-lite (drop the deck, 2 Power BI pages, sellers-only what-if, fewer tables), because I want to deliver quality.
Mock test and drills (my words): no Mock 1 on Fri 30 Oct for now; I will think about it when I start the actual SQL drills. Claude's note: both are on the never-cut list, so the 11 Nov checkpoint will miss "2+ mocks" and "baseline written".
Objections and my answers: (1) Hours: answered with my daily schedule, no number. (2) Never-cut list: answered by the same schedule; drills not started. (3) Trigger date: I declined to set one.
I would change my mind if: missing (I set no trigger).
Verdict: does not hold yet (Claude), 2026-10-29. Objection 1 has no hours figure and objection 3 has no trigger. The decision stands because it is mine.

## D-12 Date conflicts in `core.orders`: keep all orders, one flag per date pair (option C)
Status: provisional (revisit condition below). Date: 2026-10-30. Compiled by AI from my words. Claude's proposals are marked.
Claim: All 1,382 orders with a date conflict stay in `raw` and `core`; no row is changed or deleted. There is one flag per date pair: (a) delivered to the customer before the carrier hand-over (23 orders); (b) carrier hand-over before approval (1,359 orders). A KPI that uses the columns of a pair excludes only the orders flagged for that pair; a KPI that uses neither pair excludes nothing. A missing date is not a conflict (flag false, not NULL). (The NULL wording is Claude's proposal; I said yes.)
Evidence (psql on `core.orders`, 2026-10-30; typed in psql, now saved as checks 1 to 3 in `sql/06_data_quality_checks.sql`):
1. Customer-delivered before carrier hand-over: 23, all `delivered`; gap from 00:23:18 to 16 days 02:18:29.
2. Carrier hand-over before approval: 1,359 (1,350 `delivered`, 9 `shipped`); gap from 00:00:21 to 171 days 05:15:22.
3. Approval before purchase: 0.
4. Customer-delivered before purchase: 0.
5. Problem 1 or problem 2: 1,382, which is 23 + 1,359, so the two groups do not overlap. 1,382 is 1.4% of 99,441 orders.
Which KPIs are touched (Claude's reading of `docs/kpi_dictionary.md`; I did not object): K1 to K10 do not use the carrier or approval date, except that the K4 snapshot is the latest of the four event columns (lines 49-50). The Step 5 open item (`shipping_limit_date` compared with the carrier hand-over date, line 102) would use the carrier date. Not checked yet: whether any flagged order sets the K4 snapshot.
Options (the labels are Claude's): A = keep all, log the issue, write a rule only when a KPI needs one. B = exclude all 1,382 orders from every KPI. C = keep all records and exclude only inside the KPIs that use the affected columns.
Option chosen: C (my words): it uses the best of the 2 previous options, a win win solution; it keeps all the records while only giving a rule to the affected KPI. I did not give a separate reason against A or B.
Objections and my answers:
- Meaning of "accountable" (blocking): keep the data as close to the raw data as possible and add written rules, so that other people do not make false assumptions about our data or decisions, even if the rule creates extra work. The number of affected orders is now known (1,382, no overlap).
- One flag or one per pair (blocking): one per pair, because it only drops the necessary records (the rule from M-06: do not drop data without reason).
- Missing dates (optional): handled explicitly; a missing date is not a conflict. My words: "lets add the rule, its cheap so why not".
Documentation: when a KPI excludes flagged orders, its entry in `docs/kpi_dictionary.md` states the excluded count. (Claude's proposal; I said yes: "its just a documentation measure".)
I would change my mind if: the share of problem orders rises from 1.4% to maybe around 10-15%. (My words; I do not know of another condition.)
Verdict: holds (Claude), 2026-10-30. Both blocking objections are answered and the counts are known.

## D-13 Reviews written before delivery: keep all, show both groups, K10 two ways (option C)
Status: provisional (revisit condition below). Date: 2026-10-31. Compiled by AI from my words. Claude's proposals are marked.
Claim: K8 to K10 keep all reviews. The review section shows both groups of late-order reviews next to on-time: reviewed while still waiting, and reviewed after arrival. The headline is the while-waiting group. K10 appears two ways: with all late orders, and with the after-arrival group only. The gaps below are rough (about 2.0 and 0.8 stars, from rounded averages on raw review rows); the real values are computed at order level in Step 5. (The two K10 versions and the layout are Claude's wording; I said yes to the layout.)
Layout (Claude's wording; I said yes): headline = late orders reviewed while still waiting; comparison = late orders reviewed after arrival; baseline = on-time orders.
Evidence (psql, 2026-10-31; typed in psql, now saved as checks 5 to 7 in `sql/06_data_quality_checks.sql`):
1. Step 0: 85 `review_creation_date` values have a time of day; comparisons use calendar days (`::date`), as in D-07.
2. Review rows on delivered orders: 96,353 (95,824 orders). Written before the delivery day: 5,126 rows (5,100 orders), 5.3%; the largest gap is 186 days.
3. Of those, 4,777 rows are on late orders (D-07). That is 75% of the 6,409 late-order review rows. Late orders are about 6.8% of delivered orders.
4. Groups: (a) late, reviewed while waiting: 4,777 rows, average score 1.84, average days late 13.5. (b) late, reviewed after arrival: 1,632 rows, 3.53, 1.9 days late. (c) on time: 89,944 rows, 4.29, 13.5 days before the promise. The three counts add up to 96,353.
5. Mixed orders: among late orders, 4 have both an early and a later review; 2 of them have different scores (left out by M-06), 2 have the same score (see M-24).
Not verified: the explanation that the survey goes out when the estimated delivery date is due comes from Claude's memory of the Kaggle description. The numbers above do not depend on it.
Options (the labels are Claude's): A = keep all reviews, one K10. B = exclude the early reviews (K10 about 0.8). C = keep all and report both ways.
Option chosen: C (my words): the extra explanation is the point of this analysis. Headlining the reviews written while still waiting highlights the emotion of the customers and shows that it is really a problem, and the reviews after arrival are the comparison, which shows that even then the score is not good.
Objections and my answers:
- What exactly is the headline (blocking): the layout above, yes.
- "Emotion of waiting" is stronger than the data (optional for the KPI, blocking for any memo sentence): I agree to use "scored lower". The extra check shows the waiting group was also the most delayed (13.5 days against 1.9), so the low score may come from how late, not only from when the review was written.
- Orders with two reviews (optional): M-06 already drops orders whose reviews differ in score; the rest is handled by M-24.
I would change my mind if: the reviews written while waiting are much lower than the total of late-order reviews, maybe under 50% or 30% (today 75%). I would not change anything otherwise.
Verdict: holds (Claude), 2026-10-31. The blocking objection is answered and the counts are known.

## D-14 Products with no category: one extra group, "Uncategorised" (option A)
Status: provisional. Date: 2026-10-31. Compiled by AI from my words. Claude's proposals are marked.
Claim: In the Step 5 category breakdown, order items whose product has no category go into one extra group called "Uncategorised". The report shows the group's size next to it, for example "Uncategorised (1,603 items, 1.4%)". (The name and the size note are Claude's proposals; I said I do not mind.)
Evidence (psql, 2026-10-31; typed in psql, now saved as check 12 in `sql/06_data_quality_checks.sql`):
1. 610 products have no category (of 32,951), and all 610 were sold at least once.
2. 1,603 of 112,650 order items (1.4%) belong to them, across 1,451 orders.
3. The join lost and multiplied no rows (`item_rows` = 112,650).
4. K1 to K10 do not use categories (Claude's reading of `docs/kpi_dictionary.md`).
5. The same 610 products also have no name length, description length or photos (M-17), so nothing in the data lets me guess their category.
Options (the labels are Claude's): A = show them as their own group. B = leave them out of the category breakdown only (category totals then do not add up to all orders). Filling in a category was ruled out because the data holds no details to base it on.
Option chosen: A (my words): these order items do not belong to any defined category, so we put them in one extra category.
Objections and my answers:
- Group name and size (blocking): the name "Uncategorised" is Claude's proposal and I said I do not mind; the size is shown next to the group.
- Orders with items in several categories (optional): flagged for Step 5; I do not mind the extra work.
I would change my mind if: the order items with no category are a bigger chunk, maybe 20 to 30% (today 1.4%).
Claude's note, not mine: this differs from D-10's option C, because a catch-all bucket there would have merged real categories, and this group has no category to merge.
Verdict: holds (Claude), 2026-10-31. The blocking objection is answered and the counts are known.

## D-15 Region question: route distance in km; multi-seller orders left out of it (option A)
Status: provisional. Date: 2026-11-01. Compiled by AI from my words.
Claim: The region analysis asks whether the straight-line distance in km between the seller's and the customer's zip-prefix points is related to the late rate. Orders with more than one seller are left out of the distance analysis only, and the count is stated wherever the result appears. Region tables by state still keep them (D-06); distance is the one exception, because an order with two sellers has no single start point (Claude's reason; I said yes).
Why distance: a same-state or different-state flag would treat a neighbouring state and a far state as the same.
What I compare per distance band: late rate, delivery days, and whether the promised (estimated) days rise with distance.
Limit to flag: straight-line km is not the real route; terrain and roads can change the time. If it cannot be handled properly, it is flagged as a constraint. Test (Claude's proposal; I said yes): journey time from carrier hand-over to arrival against km.
Evidence: D-06 (1,278 multi-seller orders, 1.30% of the 98,666 orders in order_items). Among the 96,470 delivered orders: 95,195 have one seller, 1,275 have several (1.32%), 0 have no items (`sql/08_distance_base.sql`, query 1).
Options rejected: a same-state flag and a state-pair list (Claude's proposals; I said yes); city, because a zip prefix is finer (I said yes); B = keep multi-seller orders using one chosen seller. Reason for A (my words): "to keep things aligned with previous decisions", with the same principle: honesty and accountability.
Objections and my answers:
- Which orders? Answer: A, and flag the decision.
- Late rate alone may hide the answer, since the promise may already grow with distance. Answer: check late rate, delivery days, and whether the estimate rises with distance.
I would change my mind if: multi-seller orders were about 30 to 40% of orders (today 1.32%).
Sanity check I asked for: compute the distances of the multi-seller orders too and flag any problem; the decision stays A (run 2026-11-01; result in M-30).
Missing: band edges (decided after the distances are seen).
Verdict: holds (Claude), 2026-11-01. Both blocking objections are answered and 1.32% is far from the revisit line.

## D-16 Location of a zip prefix; weak and unplaced prefixes left out (option A)
Status: provisional (revisit if my change-my-mind line below is reached). Date: 2026-11-01. Compiled by AI from my words.
Claim: Each zip prefix is located at the median latitude and the median longitude of its points in `core.geolocation` (view `core.geo_prefix_med`); I said yes to the median as the centre. A prefix is weak when under 80% of its points lie within 50 km of that median (`core.geo_agree`); I said "I'm sure about the 80%" and yes to 50 km. Delivered one-seller orders whose seller or customer prefix is weak, or has no location, are left out of the distance analysis and counted. Today: 228 orders with a weak prefix, 213 (seller side) and 258 (customer side) with no location; 698 left out in total (0.73% of 95,195). I accepted this cost: "Yes, I accept it."
Reason (my words): the cost of the decision is minor, and even if those 228 were all guesses I would rather choose A and flag it.
Evidence (`sql/07_geo_prefix.sql`, `sql/08_distance_base.sql`, run in psql 2026-11-01): 1,000,163 geolocation rows for 19,015 prefixes. 313 prefixes have a spread over 1 degree (58 over 10). The raw rows of prefixes 28155 and 35179 hold points in Argentina, Italy and Texas under a Brazilian city label, so the table has wrong points; all customer and seller state codes are Brazilian (27 and 23 distinct). The average of 35179 sits about 300 km from its median. Agreement groups: 18,877 prefixes at 80% or more, 68 at 50 to 80, 70 under 50 (138 weak, 1,076 rows). Of the 95,195 one-seller delivered orders, 228 touch a weak prefix; under six threshold combinations (20, 50 or 100 km with 60 or 80%) 99 to 416 orders, 0.10 to 0.44%. By customer state, DF has 171 of 2,056 orders left out (8.32%), 159 with no customer location (`sql/08`, DF check, M-29); most other states are 0.4 to 1.4%; small states rest on few orders.
Options rejected: B = keep the weak-prefix orders using the median and flag them. The average as the centre (evidence above: about 300 km off for 35179). A tighter 20 km radius (Claude's option: 416 orders against 228 at 80%); I said "I see your argument on the 50 km".
Objections and my answers:
- The 50 km and 80% are defaults: I answered "test it". The six-combination result is above (99 to 416 orders, 0.10 to 0.44%). My reading: "the spread is pretty big if we consider the small scale", and 50 km with 80% "is a good middle ground". I kept 80% and 50 km.
- Leaving orders out could bias the result: I answered "test it". The by-state result is above (DF stands out, not the remote states). My answer: "check it first" (the DF prefixes with no location are the next check; a fallback centre would be a new decision).
I would change my mind if: the share of orders left out reaches about 20 to 40% (today 0.73%), which would indicate bad data quality.
Verdict: holds (Claude), 2026-11-01. Both blocking objections are answered, the defaults proposed by Claude have my yes, and 0.73% is far from my revisit line.

## D-17 DF customer prefixes with no location: left out and flagged (option A)
Status: provisional. Date: 2026-11-01. Compiled by AI from my words. Refines D-16 for DF; replaces nothing.
Claim: The 159 delivered one-seller DF orders whose customer prefix has no location stay out of the distance analysis, as in D-16. The count and the DF share are flagged wherever the distance result appears.
Reason (my words): "more safer options, and there's no point to add extra effort for this small significance. So A as long as we flag it."
Evidence (`sql/08_distance_base.sql`, DF no-location query, run in psql 2026-11-01): 159 orders over 65 prefixes (`all_orders` = 159 on every row). The largest are 70686 with 15 orders, 72005 with 12 and 71919 with 10; the top 10 prefixes hold 72; 35 prefixes have one order. 159 is 0.17% of the 95,195 one-seller delivered orders. DF has 171 of 2,056 orders left out (8.32%); with a fallback it would be about 12 (0.58%) (Claude's calculation). The structure of the query is AI-drafted from M-29 (fill-in scaffold, blanks filled by me), logged in `docs/ai_log.md`.
Options rejected: B = a fallback centre for the 65 prefixes (the median of nearby prefixes or one DF-wide centre; Claude's wording).
Objections and my answers: optional, Claude's: the 159 may not be like other DF orders (unmapped prefixes could be newer areas), so DF is shown with a gap. Interviewer question: "DF loses 8%; how do you know that doesn't bias the result?" My answer: not answered (optional).
I would change my mind if: the share of orders left out reaches about 20 to 40%, as in D-16 (today 0.73% overall; DF 8.32%).
Verdict: holds (Claude), 2026-11-01. The cost is small (159 orders, 0.17%), the numbers are known, and the revisit line is far away.

## D-18 One impossible-distance order left out by hand (option B)
Status: provisional. Date: 2026-11-02. Compiled by AI from my words. Refines D-16; replaces nothing.
Claim: Order `8ad3f1d0f96992e43566c4c82c9f6c58` (seller prefix 89288 SC, customer prefix 83252 PR, 8,677.9 km) is left out of the distance analysis by name. There is no new rule.
Reason (my words): "its already aligned small significance and dont deviate".
Evidence (`sql/11_order_km.sql`, `sql/12_km_outliers.sql`, run in psql 2026-11-02): in `core.order_km` the longest distance was 8,677.9 km; the next longest is 3,398 km, and only 1 of 94,497 orders is over 4,000 km (Brazil is roughly 4,400 km across: Claude's general knowledge). Prefix 83252 has its median at latitude 42.18, longitude -8.72 (Iberia, by Claude's general knowledge), 2 points, `near_pct` 100, so it passed the 80% test of D-16. Of 8 prefixes whose median lies outside a rough Brazil box (latitude -34 to 6, longitude -74 to -34): 53990 is a false alarm (Fernando de Noronha, 11 points); 68275, 46560 and 68379 are already left out as weak; 83252, 95130, 78131 and 18243 pass the 80% test with 1 to 2 points. Only 83252 has an order in the view (Claude's inference from the count over 4,000 km). After the exclusion (condition added to `sql/11`, view rerun 2026-11-02): 94,496 orders, maximum 3,398.49 km. Tally of orders left out of the distance analysis: 1,275 (D-15) + 698 (D-16) + 1 (D-18) = 1,974 of 96,470 delivered orders (2.05%).
Options rejected: A = a rule that treats a prefix whose median lies outside a rough Brazil box as unplaced (Claude's option).
Objections and my answers: none raised beyond the two options.
I would change my mind if: things like this turn out to be significant to the questions, for this finding and for the other findings and gaps before and after it; then I address it properly with a rule or a threshold (this is why I sometimes say 20 to 40% of all orders).
Offered and skipped: Claude offered a closer tripwire for B (a second impossible-distance order shows up, then switch to A); I skipped it for now.
Verdict: holds (Claude), 2026-11-02. One order in 94,497; the tally of 2.05% is far from my revisit line.

## D-19 D-15 test result: journey time rises with straight-line km (final)
Status: final; I revisit it if a problem appears (see the change-my-mind line). Date: 2026-11-03. Compiled by AI from my words. Carries out the test proposed in D-15; replaces nothing.
Claim: Journey days increase with straight-line distance. The median is the measure, because long journeys pull the mean up. Straight-line distance is not the real route (road, terrain and many other factors).
Evidence (`sql/15_journey_by_band.sql`, run in psql 2026-11-03; bands from M-33; journey time as in M-32): 94,496 orders, 94,491 with a valid journey time (5 without; M-32 allows at most 24). Median journey days per band: 3, 7, 8, 10, 14. Mean journey days per band: 3.94, 8.85, 10.45, 12.47, 17.13.
Options rejected: the mean as the measure.
Objections and my answers: (1) "positive correlation" was never computed, so the claim says "increase". (2) The caveat about straight-line distance is in the claim, in my words. (3) Optional, not answered.
Claude's notes, with my yes: (a) the caveat means km is a coarse proxy, not that the test failed. (b) The mean is not wrong: it also rises in every band (3.9 to 17.1); the median is used because the late tail pulls the mean (the gap between mean and median grows from 0.9 to 3.1 days).
I would change my mind if: journey days stop increasing with straight-line distance, or a band's median is not above the previous band's, or some of the numbers are off.
Verdict: holds (Claude), 2026-11-03.

## D-20 Distance and lateness: the late rate is higher in the farther bands (final)
Status: final; I revisit it if new unexpected findings appear. Date: 2026-11-03. Compiled by AI from my words. Builds on D-07, M-03 and M-33 and answers the D-15 question; replaces nothing.
Claim: Among the 94,496 delivered one-seller orders with placed prefixes (98% of the 96,470 delivered orders), the late rate is higher in the farther bands: 4.58%, 6.47%, 7.27%, 7.57% and 11.72%. The median delivery days rise from 6 to 18 and the median promised days from 16 to 33, so the promise also grows with distance. In every band the median promised days is above the median delivery days (in the far band 33 against 18), yet the far band has the highest late rate; the table does not say why. This is an association, not a cause: the distance is a straight line, and the table does not separate state, category or seller. (Wording corrected by Claude at my request; I said yes.)
Evidence (`sql/16_late_by_band.sql`, run in psql 2026-11-03): orders per band 24,343, 24,353, 22,241, 14,897 and 8,662; late orders 1,114, 1,575, 1,618, 1,127 and 1,015 (6,449 in total, under the 6,534 on all delivered orders).
Options rejected: none.
Objections and my answers: (1) "the typical order arrives 15 days early" was Claude's subtraction of two medians, so the claim quotes the two medians. (2) The causal wording ("increasing the late rate") is replaced by "higher in the farther bands", and the population is stated. (3) Optional: the claim says the table does not say why.
I would change my mind if: the late rate does not increase with the bands.
Verdict: holds (Claude), 2026-11-03.

## D-21 By-state table: customer state; states with few orders shown and marked (option C, mark at 100)
Status: final (the counts are in). Date: 2026-11-03. Compiled by AI from my words. Builds on D-06, D-07, D-08, D-15 and D-17; replaces nothing.
Claim: Late rate by customer state, all 27 states shown, the order count beside every rate, sorted by late orders. A state with under 100 delivered orders is marked "small": RR (41 orders), AP (67) and AC (80). Plan-fixed parts: customer state (02-p1 line 10, "customer regions (states)"); population and "late" (D-08: 96,470 delivered orders; D-07); multi-seller orders stay in (D-06 and D-15: "region tables by state still keep them"); the 159 DF orders with no customer location stay in (D-17 left them out of the distance analysis only).
Evidence (`sql/17_late_by_state.sql`, first run in psql 2026-11-03 with the mark at 30, which flagged no state): 96,470 orders, 6,534 late, 27 rows, shares adding to 99.99. Smallest state RR with 41 orders; three states under 100 (RR 41, AP 67, AC 80); none under 30. One order moves a state's rate by 100 divided by its orders: 2.4 points in RR (5 late orders, 12.20%), 1.5 in AP (2 late, 2.99%) and 1.3 in AC (3 late, 3.75%).
Reason (my words): "Because theres none of the state have orders count below 30, even at below hundred, theres only 3 of them." Earlier: "Okay just mark at 100, and flag those 3. Lets still choose C but mark those 3 at small." My two principles: "do not deviate out of scope much" and "do not drop records unnecessarily"; that C fits them is Claude's reading (I said yes, 2026-11-03). Claude's note (I said yes): no state has between 81 and 144 orders (AC 80, AM 145), so any mark from 81 to 145 flags the same three states.
Options rejected: B = a cut at 100 that hides the three states. A mark at 30, which flags no state, so RR's 12.20% on 5 late orders would carry no warning (Claude's wording; I said yes). A = rank only states with 30 or more would change nothing here, since no state is under 30.
Objections and my answers: (1) What counts as small? "30 for now, thats why lets see the check first before deciding"; after the check, 100. (2) A finding that names a small state? "Just flag it, and saying why we dont consider it (because of the order count is too small)": a state marked small is shown and flagged, and not considered, because its order count is too small.
Not done here, flagged: late rate by seller state. Optional; decide after Task 6, because the seller scoreboard already ranks sellers at a finer grain.
I would change my mind if: nothing would change it; the counts can only make the choice moot.
Verdict: holds (Claude), 2026-11-03. The blocking objection is answered with the counts, and the number was picked after the check, as I said.

## D-22 Late orders by customer state: where they are, not why (final)
Status: final. Date: 2026-11-03. Compiled by AI from my words. Builds on D-21 and M-34; replaces nothing.
Claim: Among the 96,470 delivered orders in 27 customer states, late orders pile up in SP (1,820 late of 40,494 orders, rate 4.49%, 27.85% of the 6,534 late orders) and RJ (1,495 late of 12,350, rate 12.11%, 22.88% of late orders). RJ's rate is higher than SP's and than the overall 6.8%. The table shows where the late orders are, not why: it does not separate straight-line distance, category or seller. It covers delivered orders only, not canceled, undelivered or other statuses, which is a limit. (Wording "seems to be a problem" replaced by Claude with "rate is higher than"; I said yes.)
Evidence (`sql/17_late_by_state.sql`, run in psql 2026-11-03 with the mark at 100): totals 96,470 and 6,534 on every row, 27 rows, shares adding to 99.99; RR, AC and AP marked small. The overall 6.8% comes from `sql/kpi_01_late_orders.sql` and `sql/kpi_04_delivery_time.sql`.
Options rejected: none. A rule for naming states to act on, and priority groups, are not part of this step (my words: how to present and frame the findings is not on this step). For the rest of Step 5 the same: check the numbers; framing, presenting and recommendations are not part of the step (my words, 2026-11-03).
Objections and my answers: (1) What makes a state "a problem"? Dropped together with the ranking; the claim says "higher". (2) "Problem" reads like a cause: "This table only shows where the late orders are, not why the late orders are there." (3) Delivered orders only: "need to be considered as a limit."
I would change my mind if: a rerun gives different numbers, because it is a count and not an estimate. (Claude's proposal; I said yes.)
Verdict: holds (Claude), 2026-11-03.

## D-23 Category table: an order counts in every category it contains (option A)
Status: final. Date: 2026-11-04. Compiled by AI from my words. Builds on D-06, D-07, D-08, D-10, D-14 and M-35; replaces nothing.
Claim: In the by-category table, an order counts in every category it contains. The category is the English label (M-35), and products with no category are the row "Uncategorised" (D-14). Each row means "delivered orders containing this category". 780 delivered orders (0.81%) hold more than one category, so the rows add to at least 97,268 order-category pairs against 96,470 distinct orders (at least 798 more, 0.83%). A note under the table says so. Plan-fixed: population and "late" (D-08, D-07); multi-seller orders stay in (D-06).
Evidence (`sql/18_multi_category_size.sql`, run in psql 2026-11-03): 96,470 delivered orders; 95,690 hold one category, 762 hold two and 18 hold three or more; 1,392 orders involve Uncategorised (1,332 + 57 + 3), under the 1,451 of D-14 (all statuses); 57 of them are in the two-category group. Sanity check (`sql/19_mixed_orders_late.sql`, run in psql 2026-11-04): the 95,690 one-category orders have 6,517 late (6.81%); the 780 mixed orders have 17 late (2.18%); total 96,470 orders and 6,534 late. Category table (`sql/20_late_by_category.sql`, run in psql 2026-11-04): 74 rows; the rows add to 97,268 order-category pairs (exactly the expected minimum) and 6,551 late (6,534 plus the 17 late mixed orders).
Reason (my words): "A because it doesn't drop unnecessary records, and doesn't make a few small portions of orders lose categorical details, which I think will make a slight confusion in visualization charts." Earlier: C "lost of details".
Options rejected: C = own group "Several categories" (those orders lose their category details; my words). D = leave them out (drops records; my words). B = count once by one item (needs a pick rule that changes the rates; Claude's wording, I said yes).
Objections and my answers: (1) Does A create bias? No records are dropped or invented, and each row is correct for its own question. One mixing effect: a mixed order counts in every category it touches, so if mixed orders are late more often, those categories' rates are pulled up. Its size was measured afterwards (`sql/19`): the mixed orders are late less often (2.18% against 6.81%), so counting them in every category pulls the rates down a little, not up, and only 17 late orders are involved. (Wording accepted: "yes write", 2026-11-04; the measured result was added the same day.) (2) The rows overlap, so a "share of all late orders" column would add to more than 100%. The category table's columns are decided in M-36: the share column is kept, with a note under the table, because on the late side only 17 orders sit in several categories, so the shares add to about 100.26% (6,551 over 6,534; 100.23% when the rounded figures are added).
Affects (flags): Task 5 category table (the note under it; its columns, decided in M-36). Task 7 (the expected row sum for the category table is the sum of each order's category count, at least 97,268, not 96,470; `sql/20` gave exactly 97,268). Step 6 (a link list of order_id and category, about 97,268 rows, and a count-each-order-once measure). Steps 8 and 9 (one sentence: orders containing the category; 780 orders appear in several).
I would change my mind if: the late rate of the 780 mixed orders is far from the rest, so the mixing effect is large; then I would look again at C with an extra column. (Claude's proposal; I said yes.)
Verdict: holds (Claude), 2026-11-04. The blocking objection is resolved by the wording above and my yes. Re-checked 2026-11-04 after `sql/19`: the gap in late rate exists but points the other way and involves 17 late orders (Claude's reading; my words: the late rate is very low so it doesn't matter).

## Minor decisions (one line each)
Claude proposed most defaults below and I answered yes or changed them. Compiled by AI from my words, 2026-10-26.
- **M-01** K4 (G2) is grouped by purchase month. (Claude's default; I said yes.)
- **M-02** SQL files: `sql/kpi_01_late_orders.sql` (K1-K3), `sql/kpi_02_overdue_g2.sql` (K4), `sql/kpi_03_seller_late_rate.sql` (K5). (Claude's default; I said yes.)
- **M-03** Delivery time (K6) = median calendar days from purchase day to delivered day, on the 96,470 delivered orders. It answers "how long does a typical order take"; the data is right-skewed (median 10, mean 12.5, 99th percentile 46, max 210). (Claude's default; I said yes after seeing the distribution.)
- **M-04** Average days late (K7) = mean calendar days late, on late orders only (mean 10.6, median 7, 6,534 orders). Reason: it gives the Head of Operations the total severity of lateness from the end-to-end delivery operation, next to the late rate. It measures severity, not cause.
- **M-05** Delivered orders with no review (646) are left out of the review KPIs only. Reason: less than 1% of delivered orders (0.67%).
- **M-06** Multi-review orders (option R-C2, strict): if all of an order's reviews give the same score, that score is kept; if they differ in any way, the order is left out of the review KPIs (202 orders; 345 multi-review orders agree). Reason: "it minimizes dropping data with no reason, while still being fair to multi-review orders." Worst case: under 0.01 stars on the average score, up to about 0.12 on the late group. Rejected: latest review (R-A), mean of reviews (R-B, breaks the 1-2 star count), dropping all multi-review orders (R-C, drops 345 orders for no reason), first review (R-D). Limit to state: the score shows how dissatisfaction relates to lateness, not why (KPI dictionary note and README Limitations).
- **M-07** Review gap (K10) = mean score of on-time orders minus mean score of late orders; positive means late orders score lower. (Claude's default; I said yes.)
- **M-08** Review KPIs use delivered orders with a usable review. (Follows from M-05; Claude's wording; I said yes.)
- **M-09** SQL files: `sql/kpi_04_delivery_time.sql` (K6-K7), `sql/kpi_05_reviews.sql` (K8-K10). (Claude's default; I said yes.)
- **M-10** Load method: A. Use `\copy` from psql, with one `load.sql` file holding one line per table. Reason (Claude's proposal; I said yes): the file shows exactly how the data was loaded, and it can be re-run. Rejected: the pgAdmin dialog (clicks, hard to repeat) and pandas (guesses types, against loading raw text first). Compiled by AI from my words, 2026-10-26.
- **M-11** Candidate primary keys, to test after the load: orders `order_id`; order_items `order_id` + `order_item_id` (Claude's default; I said yes); customers `customer_id`, because orders link to it (`customer_unique_id` is the real person, counted for information only); sellers `seller_id`. Status: tested 2026-10-27 on raw, all four keys passed: orders 99,441 rows / 99,441 distinct; order_items 112,650 rows / 112,650 distinct pairs; customers 99,441 / 99,441; sellers 3,095 / 3,095; 0 missing key values. customer_unique_id has 96,096 distinct values, 3,345 fewer than the customer_id rows. Primary keys are now created in `core`. Compiled by AI from my words, 2026-10-26.
- **M-12** Rerun protection. `sql/01_raw_ddl.sql` starts each table with `DROP TABLE IF EXISTS`, and `sql/02_load_raw.sql` (called `load.sql` in M-10) starts with `TRUNCATE` on the 4 tables, so a rerun never leaves a table with doubled rows. Reason (my words): `TRUNCATE` makes sure rows don't get loaded again on reruns. Claude proposed the DROP lines; I said yes. Compiled by AI from my words, 2026-10-27.
- **M-13** Schema for the typed tables: `core`. (Claude's default; I said yes.) Compiled by AI from my words, 2026-10-27.
- **M-14** Column types in `core` (Claude's proposal; I said yes after asking why ids and zip prefixes are not numbers). Text: all ids, status, city, state and zip prefix, because ids contain letters and a zip prefix is a label, not a quantity. Timestamp: the 5 order timestamps and `shipping_limit_date`; `NULL`s stay `NULL`. Integer: `order_item_id` (a counter). `numeric(10,2)`: `price` and `freight_value`, because money needs exact decimals. The promised date stays a timestamp; D-07's calendar-day comparison happens in the KPI SQL. Compiled by AI from my words, 2026-10-27.
- **M-15** Key of `core.reviews`: the pair `(review_id, order_id)`. Evidence (raw.reviews, Query 4 in `sql/03_check_raw_before_cast.sql`): 99,224 rows; 98,410 distinct `review_id`; 99,224 distinct pairs; 98,673 distinct `order_id`. Reason (my words): the pair count equals the row count, so the pair identifies each record. The 551 fewer distinct orders come from orders with more than one review (consistent with M-06). Rejected: `review_id` alone, because it repeats on 814 rows (Claude's correction; I said yes). Step 4: look at those 814 rows. Status: provisional. Compiled by AI from my words, 2026-10-27.
- **M-16** Column types in `core.reviews` (Claude's proposal; I said yes). Text: `review_id`, `order_id`, `review_comment_title`, `review_comment_message`. Integer: `review_score`. Timestamp: `review_creation_date` and `review_answer_timestamp`. Compiled by AI from my words, 2026-10-27.
- **M-17** Products table. Names: keep the CSV names, including `lenght` (Claude's proposal; I said yes). Types (Claude's proposal; I said yes): text for `product_id` and `product_category_name`; integer for the 7 number columns. Key: `product_id` (query 2 in `sql/03_check_raw_before_cast.sql`: 32,951 rows, 32,951 distinct, 0 missing). Missing values (query 6): 610 NULL in category, name length, description length and photos; 2 NULL in weight, length, height and width; 0 empty text. Raw and core counts are equal at 32,951 (`sql/05_reconcile_counts.sql`). Foreign key `order_items.product_id` to `products.product_id`: **added 2026-10-29**, after the orphan check. I said yes to Claude's proposal. Reason (Claude's wording, awaiting my confirmation): nothing in the check blocks it, and the database now enforces the link on every future load. Option rejected (Claude's wording): leaving it off, because it protects category joins for no cost.
**How I checked** (typed in psql, 2026-10-29):
1. Orphans: LEFT JOIN `core.order_items` to `core.products`, keep rows where the products key is NULL, excluding NULL `product_id` because a NULL never matches. Result: 0.
2. NULL `product_id` in `order_items`, counted separately because a foreign key ignores NULLs. Result: 0.
3. An orphan (an item pointing to an unknown product) is not a NULL category (a product that exists but has no label: the 610).
4. After adding it: the file re-ran with no errors; `\d core.order_items` shows 3 foreign keys (order_id, seller_id, product_id); `sql/05_reconcile_counts.sql` still gives equal raw and core counts for all 6 tables (order_items 112,650; products 32,951).
`product_id` stays nullable (0 NULLs today); NOT NULL is not decided. Status: provisional. Compiled by AI from my words, 2026-10-29.
- **M-18** Category translation table (table 7 of 9). Name `category_translation` in `raw` and `core`; column names as in the CSV; both columns `text`; key `product_category_name` (Claude's defaults; I confirmed yes). Why `text` for both: they are labels, not quantities (same logic as M-14). Checks: CSV 71 data rows (PowerShell `Import-Csv`); `COPY 71` into `raw.category_translation` (`sql/01_raw_ddl.sql`, `sql/02_load_raw.sql`); key test on raw, 71 rows, 71 distinct, 0 missing (query 7 in `sql/03_check_raw_before_cast.sql`); `INSERT 0 71` into `core` with the primary key (`sql/04_core_tables.sql`, Table 7); raw and core both 71 (`sql/05_reconcile_counts.sql`, 7 tables equal). The CSV starts with an invisible BOM mark, which is harmless because `HEADER true` skips that line. The 2 missing translations and the foreign key from products are decided in D-10. Status: provisional. Compiled by AI from my words, 2026-10-29.
- **M-19** Payments table (table 8 of 9). Name `payments`; columns as in the CSV. Types in `core` (Claude's defaults; I said yes): `order_id` and `payment_type` text; `payment_sequential` and `payment_installments` integer; `payment_value` `numeric(10,2)`. Key: the pair (`order_id`, `payment_sequential`). Foreign key `payments.order_id` to `orders.order_id`: added (Claude's default; I said yes). Evidence (2026-10-29): CSV 103,886 and `COPY 103886`; query 8 on raw: 103,886 rows, 99,440 distinct orders, 103,886 distinct pairs, 0 missing; query 9: 0 NULL and 0 empty in the 3 cast columns; orphan check against `core.orders`: 0; `INSERT 0 103886`; raw equals core. Several payments per order: 4,446 more rows than orders. One order has no payment row (99,441 orders less 99,440; to verify in Step 4). Status: provisional. Compiled by AI from my words, 2026-10-29.
- **M-20** Geolocation table (table 9 of 9). Name `geolocation`; columns as in the CSV; types in `core`: zip prefix, city and state text, `geolocation_lat` and `geolocation_lng` `numeric` (Claude's defaults; I proceeded without objecting). The prefix is quoted text with leading zeros, so it stays text. **No primary key and no foreign key**, because a zip prefix repeats across many rows. Collapsing to one row per prefix: not decided; postponed until an analysis uses it (Claude's proposal). Loaded in full because of D-11. Evidence: CSV 1,000,163 and `COPY 1000163`; query 10: 19,015 distinct prefixes, 0 missing; query 11: 0 NULL and 0 empty in lat and lng; `INSERT 0 1000163`; raw equals core. No KPI uses this table yet. Status: provisional. Compiled by AI from my words, 2026-10-29. Update 2026-11-01: collapsing to one point per prefix is now decided, see D-16.
- **M-21** `NOT NULL` on `core.order_items.product_id`: yes. Reason (my words): it maintains the data quality and ensures a missing product_id is caught in the future. There are 0 NULL `product_id` values today (M-17), so no row is lost. Added to `sql/04_core_tables.sql` (Table 2 block, written by me) on 2026-10-30: the file re-ran with no error, `\d core.order_items` shows `not null` for `product_id`, and `sql/05_reconcile_counts.sql` still shows equal raw and core counts. The comment on that line is AI-drafted from M-21 (the file comment itself does not carry the mark; it is logged in `docs/ai_log.md`). Optional objection (an interviewer would ask why add a rule the data already obeys): not answered. Compiled by AI from my words, 2026-10-30.
- **M-22** The data-quality log is `docs/data_quality_log.md`. I first accepted `docs/dq_log.md` and then asked for a more self-explanatory name; Claude suggested this one and I proceeded without objecting. Compiled by AI from my words, 2026-10-30.
- **M-23** The 1 delivered order that arrived on its purchase day (12:48:07 after purchase, of 96,470 delivered orders) is kept and logged in `docs/data_quality_log.md`; no visible effect on K6 (median 10 days, M-03). (Claude's default; I proceeded without objecting.) Compiled by AI from my words, 2026-10-30.
- **M-24** An order with at least one review written before the delivery day counts in the "reviewed while waiting" group (any-early rule). It applies to the 2 late orders whose early and later reviews give the same score; the 2 mixed orders with different scores are already left out by M-06. Reason (Claude's wording; I said yes): the customer did write while still waiting, and no order is dropped without reason. Compiled by AI from my words, 2026-10-31.
- **M-25** The 1 delivered order with no payment row (`bfbd0f9bdef84302105ad712db648a6c`, purchased 2016-09-15, delivered 2016-11-09; found with a LEFT JOIN from `core.orders` to `core.payments` keeping the rows with no match, typed in psql 2026-10-31) is kept and logged. No KPI K1 to K10 uses payments (0 mentions in `docs/kpi_dictionary.md`). Caveat: a later payment-based number such as revenue would miss this order. The data does not say why the payment is missing. (Claude's default; I said yes: "keep it, as long as it is recorded".) Compiled by AI from my words, 2026-10-31.
- **M-26** Zero freight on 383 of 112,650 `order_items` rows (0.34%) is kept and logged. The same query (typed in psql 2026-10-31) found 0 negative prices, 0 zero prices, 0 negative freight and 0 missing values. Free shipping is plausible but not verified. No KPI K1 to K10 uses price or freight (0 mentions in `docs/kpi_dictionary.md`). Caveat: a later price-based number such as revenue or freight cost would need a rule for these rows. (Claude's default; I said yes.) Compiled by AI from my words, 2026-10-31.
- **M-27** `review_id` shared by several orders: 789 review_ids appear on 1,603 rows (814 extra rows, which ties to M-15). Every repeated `review_id` has the same score on all its rows (0 with different scores), and all 789 belong to one person (`customer_unique_id`), so they are one customer's review attached to several of that customer's orders. The comment text was not compared. All rows are kept; each order keeps its own `(review_id, order_id)` row (M-15, M-06); the effect on K8 is negligible. (Claude's default; I said yes, and I did not mind the extra check.) Compiled by AI from my words, 2026-10-31.
- **M-28** The prefix views `core.geo_prefix` (average and spread), `core.geo_prefix_med` (median) and `core.geo_agree` (share of a prefix's points within 20, 50 and 100 km of its median) are views in schema `core`, defined in `sql/07_geo_prefix.sql`; nothing is copied. (Claude's default; I wrote them that way.) Compiled by AI from my words, 2026-11-01.
- **M-29** Check on DF (Claude's proposal; I said yes and asked for the draft in chat): grain = delivered one-seller orders whose customer state is DF, same joins as the left-out count. Expected 2,056 orders and 171 left out. Result, run 2026-11-01: 2,056 and 171; customer prefix with no location 159, customer prefix weak 3, seller prefix with no location 4, seller prefix weak 6 (the reasons overlap by one order). The query is AI-drafted from this record (`sql/08_distance_base.sql`, logged in `docs/ai_log.md`). Compiled by AI from my words, 2026-11-01.
- **M-30** Multi-seller sanity check (D-15): no flag line; the numbers are reported as the caveat (option C). Reason (my words): "we already decide to not include this multiple seller orders", "so that we can move on fastly and not deviate from our scope to much", and "we do the sanity check just so that we knew exactly what we cut". Evidence (`sql/10_multi_seller_distance.sql`, view `core.multi_seller_km`, run in psql 2026-11-01): of the 1,275 multi-seller delivered orders, 1,267 have at least one seller placed (8 have none under D-16's location rule) and 1,262 have two or more. Gap = farthest seller's km minus nearest seller's km: median 111 km, 90th percentile 488 km, maximum 2,337 km. Rejected (Claude's options): A = a fixed line such as 500 km; B = a relative line (far seller more than twice as far as the near one). The view and the summary are AI-drafted from D-15 (scaffold; logged in `docs/ai_log.md`). Status: final. Compiled by AI from my words, 2026-11-02.
- **M-31** Check before choosing for journey time (D-12): compare the median journey time of the pair-b orders (carrier hand-over before approval) with the median of the other delivered orders, and decide after seeing the numbers (my words: "check first, then decide"). The cut-off for "far apart" was therefore not set before the data; this is weaker than setting it first. Claude's proposals, each with my yes: journey time in whole calendar days (as in D-07 and M-03); an extra count of orders that have a journey time; the file `sql/13_journey_time_check.sql`. Groups: the 23 delivered-before-carrier orders, the pair-b orders, all others; they must add up to 96,470. Status: provisional. Compiled by AI from my words, 2026-11-02.
- **M-32** Journey time (D-12): exclude only the 23 orders delivered before the carrier hand-over (option B). Reason (my words): "it's not dropping unnecessary orders". Evidence (`sql/13_journey_time_check.sql`, run in psql 2026-11-02): pair a has 23 orders (median -2 days), pair b has 1,350 (median 6), others 95,097 (median 7); they add up to 96,470. One delivered order has no carrier date, so it has no journey time. Cost: 23 orders (0.02%); the tally of orders left out becomes at most 1,997 of 96,470 (2.07%), because some of the 23 may already be in the 1,974. Rejected: A, which would exclude both pairs (up to 1,373 orders). Limit: the median shows the typical order, not a possible tail of badly wrong dates (not checked). Whole calendar days come from M-31. The query is a scaffold AI-drafted from M-31 (logged in `docs/ai_log.md`). Status: provisional. Compiled by AI from my words, 2026-11-02.
- **M-33** Distance bands (D-15): five bands with edges 0, 200, 450, 800 and 1,500 km, with "under" at each edge (200 km falls in band 2). Reason (my words): these bands look "more realistic" than exact quartiles, because shorter delivery ranges tend to have more orders in e-commerce (my example: I ordered online much less when I lived in North Sulawesi than in Bandung, because the sellers were far away). Claude's flag, no objection raised: this demand reason is a hypothesis, not tested; the data shows where orders went, not why, and my example is Indonesia while this data is Brazil. Evidence (`sql/14_km_spread.sql`, run in psql 2026-11-03): 94,496 orders; minimum 0 km, quartiles 183, 433 and 798 km, 90th percentile 1,458 km, maximum 3,398.49 km. Orders per band (`sql/15_journey_by_band.sql`): 24,343, 24,353, 22,241, 14,897 and 8,662. Rejected: exact quartile edges (183, 433, 798). (Claude's proposal; I said yes.) Compiled by AI from my words, 2026-11-03.
- **M-34** By-state columns (D-21): delivered orders, late orders, late rate and share of all late orders; sorted by late orders, largest first; file `sql/17_late_by_state.sql`. Check: 96,470 orders and 6,534 late, shares adding to about 100. (Claude's default; I said "OK".) The layout of the query is AI-drafted from D-21 and M-34 (Claude's example on different data; to be logged in `docs/ai_log.md`). Status: final. Compiled by AI from my words, 2026-11-03.
- **M-35** Category key (Task 5): an order item's category is the English label in `core.category_translation` (D-10), not the Portuguese name, because readers see the English label (D-10) and the 73 Portuguese names map to 73 distinct English labels (check run 2026-11-04: 73 rows, 73 distinct labels), so grouping by English cannot merge two categories. Items whose product has no category are `Uncategorised` (D-14). File `sql/18_multi_category_size.sql` (layout AI-drafted from D-14, D-10 and D-08). (Claude's default; I said yes.) Reason corrected 2026-11-04 after my check (my yes to the new wording). Status: final. Compiled by AI from my words, 2026-11-03.
- **M-36** Category table columns (D-23): orders containing the category, late orders, late rate, share of all late orders, and a mark; sorted by late orders (largest first), then by name; file `sql/20_late_by_category.sql`. The share's denominator is the 6,534 distinct late orders, not the sum of the rows. Note under the table (and in Steps 8 and 9): the rows overlap, because an order with several categories counts in each; the order counts add to 97,268 against 96,470 orders, and the shares add to about 100.26% (6,551 over 6,534; 100.23% when the rounded figures are added) instead of 100%; only 17 late orders sit in several categories. Check (run 2026-11-04): total_orders 96,470, total_late 6,534, total_pairs 97,268, 74 rows, Uncategorised 1,392 orders. (Claude's default; I said yes and asked that the notes about the shares are kept.) The layout of the query is AI-drafted from D-23, M-35 and D-21 (Claude's example on different data; logged in `docs/ai_log.md`). Status: final. Compiled by AI from my words, 2026-11-04.
- **M-37** Small mark for categories (D-23): categories under 100 delivered orders are marked `small`, the same line as for states (D-21); 22 of the 74 categories are marked and the smallest has 2 orders. All of them stay in the table; none is merged or dropped. Seen in the `sql/20` output before it was made final. (Claude's default; I said yes, keep it as final.) Status: final. Compiled by AI from my words, 2026-11-04.
