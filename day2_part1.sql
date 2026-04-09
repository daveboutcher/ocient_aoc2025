-- Advent of Code 2025 - Day 2, Part 1
-- Find all "doubled" product IDs (digit string repeated twice, e.g. 123123)
-- within given ranges and sum them.
--
-- A 2k-digit doubled number = n * (10^k + 1) where n is a k-digit number.
-- For each range and k, compute valid n values arithmetically and use
-- the sum-of-consecutive-integers formula. No iteration needed.
WITH d AS (SELECT 0 AS v UNION ALL SELECT 1 UNION ALL SELECT 2 UNION ALL SELECT 3
      UNION ALL SELECT 4 UNION ALL SELECT 5 UNION ALL SELECT 6
      UNION ALL SELECT 7 UNION ALL SELECT 8 UNION ALL SELECT 9),
nums AS (
    SELECT a.v * 100 + b.v * 10 + c.v + 1 AS n FROM d a, d b, d c
),
ranges AS (
    SELECT CAST(SPLIT_PART(SPLIT_PART(i.line, ',', nums.n), '-', 1) AS BIGINT) AS lo,
           CAST(SPLIT_PART(SPLIT_PART(i.line, ',', nums.n), '-', 2) AS BIGINT) AS hi
    FROM day2.input i
    CROSS JOIN nums
    WHERE SPLIT_PART(i.line, ',', nums.n) != ''
),
ks AS (
    SELECT CAST(1 AS BIGINT) AS k
    UNION ALL SELECT 2 UNION ALL SELECT 3
    UNION ALL SELECT 4 UNION ALL SELECT 5 UNION ALL SELECT 6
    UNION ALL SELECT 7 UNION ALL SELECT 8 UNION ALL SELECT 9
),
params AS (
    SELECT
        r.lo,
        r.hi,
        POWER(CAST(10 AS BIGINT), k) + 1 AS m,
        POWER(CAST(10 AS BIGINT), k - 1) AS n_min,
        POWER(CAST(10 AS BIGINT), k) - 1 AS n_max
    FROM ranges r
    CROSS JOIN ks
),
bounds AS (
    SELECT
        m,
        GREATEST((lo + m - 1) / m, n_min) AS n_lo,
        LEAST(hi / m, n_max) AS n_hi
    FROM params
)
SELECT SUM(
    CASE WHEN n_lo <= n_hi
         THEN m * (n_hi - n_lo + 1) * (n_lo + n_hi) / 2
         ELSE 0
    END
) AS answer
FROM bounds;
