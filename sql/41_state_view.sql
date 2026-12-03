-- Grain: one row per customer state (core.customers.customer_state).
-- Expected: Check 1 returns 27 | 27 | 0; both Check 2 queries return 0 rows.
CREATE OR REPLACE VIEW core.v_state AS
SELECT DISTINCT customer_state
FROM core.customers;

-- Check 1: the view on its own.
SELECT
    COUNT(*) AS n,
    COUNT(DISTINCT customer_state) AS n_distinct,
    COUNT(*) FILTER (WHERE customer_state IS NULL) AS n_null
FROM core.v_state;

-- Check 2: states of core.v_k4_orders that the list does not have.
SELECT customer_state FROM core.v_k4_orders
EXCEPT
SELECT customer_state FROM core.v_state;

-- Check 2: states of core.v_model_orders that the list does not have.
SELECT customer_state FROM core.v_model_orders
EXCEPT
SELECT customer_state FROM core.v_state;
