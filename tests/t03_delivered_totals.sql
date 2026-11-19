-- Grain: input = one row per delivered order (core.v_delivered); output = one row with the two totals, only when a total is not the recorded one (0 rows = pass).
-- Expected: 0 rows. The recorded totals are 96,470 delivered orders and 6,534 late (D-07, D-08; sql/kpi_01).
-- Fails if: a row comes back; it shows the actual n and n_late, so the message is readable.
-- AI-drafted from M-65 at my request (query written by Claude; I read it and ran it).
SELECT
    n,
    n_late
FROM (
    SELECT
        COUNT(*) AS n,
        COUNT(*) FILTER (WHERE is_late) AS n_late
    FROM core.v_delivered
) AS c
WHERE
    n <> 96470
    OR n_late <> 6534;
