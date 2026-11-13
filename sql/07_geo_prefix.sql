-- Grain: one row per zip prefix.
-- Expected: 19,015 rows, one per prefix (D-16).
CREATE OR REPLACE VIEW core.geo_prefix AS
SELECT  geolocation_zip_code_prefix,
        AVG(geolocation_lat) AS avg_lat,
        AVG(geolocation_lng) AS avg_long,
        MAX(geolocation_lat) - MIN(geolocation_lat) AS lat_spread,
        MAX(geolocation_lng) - MIN(geolocation_lng) AS long_spread,
        COUNT(*) AS n_rows
FROM core.geolocation
GROUP BY geolocation_zip_code_prefix;

-- Grain: one row per spread group.
-- Expected: the groups add to 19,015 areas and 1,000,163 pings; groups c and d together are 313 areas, d alone 58 (D-16, run 1 Nov 2026).
SELECT  CASE WHEN GREATEST(lat_spread, long_spread) <= 0.1 THEN 'a: up to 0.1'
            WHEN GREATEST(lat_spread, long_spread) <= 1 THEN 'b: 0.1 to 1'
            WHEN GREATEST(lat_spread, long_spread) <= 10 THEN 'c: 1 to 10'
            ELSE 'd: over 10'
        END AS spread_group,
        COUNT(*) AS areas,
        SUM(n_rows) AS pings,
        SUM(COUNT(*)) OVER() AS all_areas
FROM core.geo_prefix
GROUP BY 1
ORDER BY 1;

-- Grain: one row per zip prefix.
CREATE OR REPLACE VIEW core.geo_prefix_med AS
SELECT  geolocation_zip_code_prefix,
        PERCENTILE_CONT(0.5) WITHIN GROUP (ORDER BY geolocation_lat) AS med_lat,
        PERCENTILE_CONT(0.5) WITHIN GROUP (ORDER BY geolocation_lng) AS med_long
FROM core.geolocation
GROUP BY geolocation_zip_code_prefix;

-- Grain: one row per zip prefix.
-- Distance formula: AI-drafted from D-15 (same as sql/09).
CREATE OR REPLACE VIEW core.geo_agree AS
WITH d AS (
    SELECT p.geolocation_zip_code_prefix,
            2 * 6371 * ASIN(SQRT(
              SIN(RADIANS(m.med_lat - p.geolocation_lat) / 2) ^ 2
            + COS(RADIANS(p.geolocation_lat)) * COS(RADIANS(m.med_lat))
            * SIN(RADIANS(m.med_long - p.geolocation_lng) / 2) ^ 2
          )) AS km
    FROM core.geolocation AS p
    JOIN core.geo_prefix_med  AS m ON m.geolocation_zip_code_prefix = p.geolocation_zip_code_prefix
)
SELECT  geolocation_zip_code_prefix,
        COUNT(*) AS n_rows,
        COUNT(*) FILTER (WHERE km <= 50) AS near,
        ROUND(100.0 * COUNT(*) FILTER (WHERE km <= 50) / COUNT(*), 1) AS near_pct,
        ROUND(100.0 * COUNT(*) FILTER (WHERE km <= 20)  / COUNT(*), 1) AS pct_20,
        ROUND(100.0 * COUNT(*) FILTER (WHERE km <= 100) / COUNT(*), 1) AS pct_100
FROM d
GROUP BY geolocation_zip_code_prefix;

-- Grain: one row per agreement group.
-- Expected: 18,877 areas at 80 or more, 68 at 50 to 80, 70 under 50 (138 weak, 1,076 rows); the groups add to 19,015 (D-16, run 1 Nov 2026).
SELECT  CASE WHEN near_pct >= 80 THEN 'a: 80 or more'
            WHEN near_pct >= 50 THEN 'b: 50 to 80'
            ELSE 'c: under 50'
        END AS agree_group,
        COUNT(*) AS areas,
        SUM(n_rows) AS pings,
        ROUND(avg(n_rows), 1) AS avg_rows,
        SUM(COUNT(*)) OVER () AS all_areas
FROM core.geo_agree
GROUP BY 1
ORDER BY 1;