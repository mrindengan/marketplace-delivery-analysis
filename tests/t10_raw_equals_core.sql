-- Grain: input = one row per table (9 tables): raw row count next to core row count; output = one row per table that breaks its rule (0 rows = pass).
-- Expected: 0 rows. Each core table has the same row count as its raw table, except core.category_translation, which must be exactly raw + 2 (the two hand-added labels of D-10; raw 71, core 73).
-- Fails if: a row comes back; it shows the raw and core counts and the difference. The category translation table comes back too if its difference is not exactly 2.
-- AI-drafted from M-65 at my request (query written by Claude; I read it and ran it).
WITH counts AS (
    SELECT  'orders' AS tbl,
            (SELECT COUNT(*) FROM raw.orders) AS raw_rows,
            (SELECT COUNT(*) FROM core.orders) AS core_rows
    UNION ALL
    SELECT  'order_items',
            (SELECT COUNT(*) FROM raw.order_items),
            (SELECT COUNT(*) FROM core.order_items)
    UNION ALL
    SELECT  'customers',
            (SELECT COUNT(*) FROM raw.customers),
            (SELECT COUNT(*) FROM core.customers)
    UNION ALL
    SELECT  'sellers',
            (SELECT COUNT(*) FROM raw.sellers),
            (SELECT COUNT(*) FROM core.sellers)
    UNION ALL
    SELECT  'reviews',
            (SELECT COUNT(*) FROM raw.reviews),
            (SELECT COUNT(*) FROM core.reviews)
    UNION ALL
    SELECT  'products',
            (SELECT COUNT(*) FROM raw.products),
            (SELECT COUNT(*) FROM core.products)
    UNION ALL
    SELECT  'category_translation',
            (SELECT COUNT(*) FROM raw.category_translation),
            (SELECT COUNT(*) FROM core.category_translation)
    UNION ALL
    SELECT  'payments',
            (SELECT COUNT(*) FROM raw.payments),
            (SELECT COUNT(*) FROM core.payments)
    UNION ALL
    SELECT  'geolocation',
            (SELECT COUNT(*) FROM raw.geolocation),
            (SELECT COUNT(*) FROM core.geolocation)
)
SELECT  tbl,
        raw_rows,
        core_rows,
        core_rows - raw_rows AS diff
FROM counts
WHERE (tbl <> 'category_translation' AND core_rows <> raw_rows)
    OR (tbl = 'category_translation' AND core_rows - raw_rows <> 2)
ORDER BY tbl;
