-- Grain: one row per delivered order and category (the link list of D-23).
-- Expected: 97,268 rows, 96,470 distinct orders, 74 categories, 97,268 distinct pairs, 0 empty categories, 1,392 Uncategorised;
--   joined to core.v_model_orders: 6,551 late pairs from 6,534 late orders (M-76). Any other number is a fail.
-- Reads core.v_delivered (M-41); same joins and label as sql/20 (D-23, M-35). The late flag stays on core.v_model_orders.
CREATE OR REPLACE VIEW core.v_order_category AS
-- DISTINCT: an order with two items of the same category must give one pair, not two.
SELECT DISTINCT
    v.order_id,
    -- no category, or no translation, becomes 'Uncategorised' (D-14, M-35)
    COALESCE(t.product_category_name_english, 'Uncategorised') AS category
FROM core.v_delivered AS v
JOIN core.order_items AS i ON i.order_id = v.order_id
JOIN core.products AS p ON p.product_id = i.product_id
-- LEFT JOIN, so products without a translated category stay in
LEFT JOIN core.category_translation AS t ON t.product_category_name = p.product_category_name;

-- Check 1: the view on its own. n_pairs counts distinct (order, category) pairs and must equal n_rows; n_null must be 0.
SELECT
    COUNT(*) AS n_rows,
    COUNT(DISTINCT order_id) AS n_orders,
    COUNT(DISTINCT category) AS n_categories,
    COUNT(DISTINCT(order_id, category)) AS n_pairs,
    COUNT(*) FILTER (WHERE category IS NULL) AS n_null,
    COUNT(*) FILTER (WHERE category = 'Uncategorised') AS n_unc
FROM core.v_order_category;

-- Check 2: against the order view. Late pairs count an order once per category; late orders count it once (M-56).
SELECT
    COUNT(*) FILTER (WHERE m.is_late) AS n_late_pairs,
    COUNT(DISTINCT c.order_id) FILTER (WHERE m.is_late) AS n_late_orders
FROM core.v_order_category AS c
JOIN core.v_model_orders AS m ON m.order_id = c.order_id;
