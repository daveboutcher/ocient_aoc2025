-- Advent of Code 2025 - Day 2, Part 2
-- Find all IDs made of a digit sequence repeated 2+ times, sum them.
-- A number with digit-length d = k*r (r>=2) formed by repeating a
-- k-digit number n is: n * repunit(k, r) where
-- repunit(k,r) = (10^(k*r) - 1) / (10^k - 1).
-- We enumerate (k, r) pairs, expand ranges via a numbers table,
-- deduplicate with SUM(DISTINCT), then return the answer.
BEGIN QUERY DATAFLOW

    -- Numbers table 0..999 for expanding ranges into individual values
    CREATE TABLE #nums (n INT NOT NULL);
    INSERT INTO #nums
    SELECT a.v * 100 + b.v * 10 + c.v
    FROM (SELECT 0 AS v UNION ALL SELECT 1 UNION ALL SELECT 2 UNION ALL SELECT 3 UNION ALL SELECT 4 UNION ALL SELECT 5 UNION ALL SELECT 6 UNION ALL SELECT 7 UNION ALL SELECT 8 UNION ALL SELECT 9) a,
         (SELECT 0 AS v UNION ALL SELECT 1 UNION ALL SELECT 2 UNION ALL SELECT 3 UNION ALL SELECT 4 UNION ALL SELECT 5 UNION ALL SELECT 6 UNION ALL SELECT 7 UNION ALL SELECT 8 UNION ALL SELECT 9) b,
         (SELECT 0 AS v UNION ALL SELECT 1 UNION ALL SELECT 2 UNION ALL SELECT 3 UNION ALL SELECT 4 UNION ALL SELECT 5 UNION ALL SELECT 6 UNION ALL SELECT 7 UNION ALL SELECT 8 UNION ALL SELECT 9) c;

    -- Parse comma-separated ranges from raw input line
    CREATE TABLE #ranges (lo BIGINT NOT NULL, hi BIGINT NOT NULL);
    INSERT INTO #ranges
    SELECT CAST(SPLIT_PART(SPLIT_PART(i.line, ',', n.n + 1), '-', 1) AS BIGINT),
           CAST(SPLIT_PART(SPLIT_PART(i.line, ',', n.n + 1), '-', 2) AS BIGINT)
    FROM day2.input i
    CROSS JOIN #nums n
    WHERE SPLIT_PART(i.line, ',', n.n + 1) != '';

    CREATE TABLE #invalid_ids (id BIGINT NOT NULL);

    DECLARE @k INT;
    DECLARE @r INT;
    DECLARE @rep BIGINT;
    DECLARE @n_min BIGINT;
    DECLARE @n_max BIGINT;

    SET @k = 1;
    WHILE (@k <= 9) MAX ITERATIONS 9 DO
        SET @r = 2;
        WHILE (@r <= 18 / @k) MAX ITERATIONS 18 DO
            SET @rep = (POWER(CAST(10 AS BIGINT), @k * @r) - 1)
                     / (POWER(CAST(10 AS BIGINT), @k) - 1);
            SET @n_min = POWER(CAST(10 AS BIGINT), @k - 1);
            SET @n_max = POWER(CAST(10 AS BIGINT), @k) - 1;

            INSERT INTO #invalid_ids
            SELECT @rep * (bounds.n_lo + CAST(#nums.n AS BIGINT))
            FROM (
                SELECT GREATEST((lo + @rep - 1) / @rep, @n_min) AS n_lo,
                       LEAST(hi / @rep, @n_max) AS n_hi
                FROM #ranges
            ) bounds
            JOIN #nums ON CAST(#nums.n AS BIGINT) <= bounds.n_hi - bounds.n_lo
            WHERE bounds.n_lo <= bounds.n_hi;

            SET @r = @r + 1;
        END WHILE;
        SET @k = @k + 1;
    END WHILE;

    RETURN SELECT SUM(DISTINCT id) AS answer FROM #invalid_ids;

END DATAFLOW;
