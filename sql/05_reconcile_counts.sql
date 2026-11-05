-- Grain: one row per table (9 rows): raw row count next to core row count.
-- AI line: Grain comment AI-drafted from this file's own code (sweep, 5 Nov 2026); comment only, no query changed.
SELECT 'orders' AS tbl,
        (SELECT COUNT(*) FROM raw.orders)  AS raw_rows,
        (SELECT COUNT(*) FROM core.orders) AS core_rows
UNION ALL
SELECT 'order_items',
        (SELECT COUNT(*) FROM raw.order_items),
        (SELECT COUNT(*) FROM core.order_items)
UNION ALL
SELECT 'customers',
        (SELECT COUNT(*) FROM raw.customers),
        (SELECT COUNT(*) FROM core.customers)
UNION ALL
SELECT 'sellers',
        (SELECT COUNT(*) FROM raw.sellers),
        (SELECT COUNT(*) FROM core.sellers)
UNION ALL
SELECT 'reviews',
        (SELECT COUNT(*) FROM raw.reviews),
        (SELECT COUNT(*) FROM core.reviews)
UNION ALL
SELECT 'products',
        (SELECT COUNT(*) FROM raw.products),
        (SELECT COUNT(*) FROM core.products)
UNION ALL
SELECT 'category_translation',
        (SELECT COUNT(*) FROM raw.category_translation),
        (SELECT COUNT(*) FROM core.category_translation)
UNION ALL
SELECT 'payments',
        (SELECT COUNT(*) FROM raw.payments),
        (SELECT COUNT(*) FROM core.payments)
UNION ALL
SELECT 'geolocation',
        (SELECT COUNT(*) FROM raw.geolocation),
        (SELECT COUNT(*) FROM core.geolocation);