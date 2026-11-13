-- Grain: one row; one hard-coded pair of points (lat, lng) to one distance in km.
-- Expected: one row, km = 360.62 (run 13 Nov 2026, M-58).
-- One row, two points to km.
-- AI-drafted from D-15 (standard great-circle formula).
SELECT  2 * 6371 * ASIN(SQRT(                      -- 6371 = Earth's radius in km
            SIN(RADIANS(22.91 - 23.55) / 2) ^ 2    -- latitude gap (RADIANS turns degrees into angles)
          + COS(RADIANS(23.55)) * COS(RADIANS(22.91))
          * SIN(RADIANS(43.17 - 46.63) / 2) ^ 2  -- longitude gap
        )) AS km;