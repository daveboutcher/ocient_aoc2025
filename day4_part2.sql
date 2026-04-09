-- Advent of Code 2025 - Day 4, Part 2
-- Cascade removal: repeatedly remove rolls with < 4 adjacent rolls
-- until no more can be removed. Count total removed.
--
-- Strategy: encode (r,c) as k = r*1000+c. Each iteration, expand each
-- roll into 8 neighbor-key rows, equality-join with rolls to count
-- neighbors (enables hash join = O(N) instead of BETWEEN = O(N^2)).
-- Uses the Drop/Rename Swap pattern for efficient iteration.
BEGIN QUERY DATAFLOW

    -- Generate positions 1..200
    CREATE TABLE #pos (pos INT NOT NULL);
    INSERT INTO #pos
    SELECT a.v * 100 + b.v * 10 + c.v + 1
    FROM (SELECT 0 AS v UNION ALL SELECT 1 UNION ALL SELECT 2) a,
         (SELECT 0 AS v UNION ALL SELECT 1 UNION ALL SELECT 2 UNION ALL SELECT 3 UNION ALL SELECT 4 UNION ALL SELECT 5 UNION ALL SELECT 6 UNION ALL SELECT 7 UNION ALL SELECT 8 UNION ALL SELECT 9) b,
         (SELECT 0 AS v UNION ALL SELECT 1 UNION ALL SELECT 2 UNION ALL SELECT 3 UNION ALL SELECT 4 UNION ALL SELECT 5 UNION ALL SELECT 6 UNION ALL SELECT 7 UNION ALL SELECT 8 UNION ALL SELECT 9) c
    WHERE a.v * 100 + b.v * 10 + c.v + 1 <= 200;

    -- 8 neighbor offsets encoded as dk values for k = r*1000 + c
    CREATE TABLE #offsets (dk INT NOT NULL);
    INSERT INTO #offsets VALUES (-1001), (-1000), (-999), (-1), (1), (999), (1000), (1001);

    -- Parse grid into encoded roll keys
    CREATE TABLE #rolls (k INT NOT NULL);
    INSERT INTO #rolls
    SELECT i.line_num * 1000 + p.pos
    FROM day4.input i
    JOIN #pos p ON p.pos <= LENGTH(i.line)
    WHERE SUBSTRING(i.line, p.pos, 1) = '@';

    -- Staging table for survivors
    CREATE TABLE #next (k INT NOT NULL);

    DECLARE @removed INT = 1;
    DECLARE @total INT = 0;

    WHILE (@removed > 0) MAX ITERATIONS 200 DO
        -- Expand each roll into 8 neighbor keys, equality-join to count,
        -- keep only survivors with >= 4 neighbors.
        TRUNCATE TABLE #next;
        INSERT INTO #next
        SELECT t.k FROM (
            SELECT a.k, COUNT(b.k) AS cnt
            FROM #rolls a
            CROSS JOIN #offsets o
            LEFT JOIN #rolls b ON b.k = a.k + o.dk
            GROUP BY a.k
        ) t
        WHERE t.cnt >= 4;

        SET @removed = (SELECT COUNT(*) FROM #rolls) - (SELECT COUNT(*) FROM #next);
        SET @total = @total + @removed;

        TRUNCATE TABLE #rolls;
        INSERT INTO #rolls SELECT * FROM #next;
    END WHILE;

    RETURN SELECT @total AS answer;

END DATAFLOW;
