-- Advent of Code 2025 - Day 7, Part 1
-- Tachyon beam simulation: beam enters at S, moves down.
-- At '^' splitters, beam splits into left and right.
-- Beams merge when they reach the same position.
-- Count total number of splits.
-- Optimization: only process rows that contain splitters.
BEGIN QUERY DATAFLOW

    -- Generate positions 1..200
    CREATE TABLE #pos (pos INT NOT NULL);
    INSERT INTO #pos
    SELECT a.v * 100 + b.v * 10 + c.v + 1
    FROM (SELECT 0 AS v UNION ALL SELECT 1) a,
         (SELECT 0 AS v UNION ALL SELECT 1 UNION ALL SELECT 2 UNION ALL SELECT 3 UNION ALL SELECT 4 UNION ALL SELECT 5 UNION ALL SELECT 6 UNION ALL SELECT 7 UNION ALL SELECT 8 UNION ALL SELECT 9) b,
         (SELECT 0 AS v UNION ALL SELECT 1 UNION ALL SELECT 2 UNION ALL SELECT 3 UNION ALL SELECT 4 UNION ALL SELECT 5 UNION ALL SELECT 6 UNION ALL SELECT 7 UNION ALL SELECT 8 UNION ALL SELECT 9) c
    WHERE a.v * 100 + b.v * 10 + c.v + 1 <= 200;

    -- Parse grid: store only splitter positions (row, col)
    CREATE TABLE #splitters (r INT NOT NULL, c INT NOT NULL);
    INSERT INTO #splitters
    SELECT i.line_num, p.pos
    FROM day7.input i
    JOIN #pos p ON p.pos <= LENGTH(i.line)
    WHERE SUBSTRING(i.line, p.pos, 1) = '^';

    -- Ordered list of distinct rows that have splitters
    CREATE TABLE #srows (seq INT NOT NULL, r INT NOT NULL);
    INSERT INTO #srows
    SELECT ROW_NUMBER() OVER (ORDER BY r) AS seq, r
    FROM (SELECT DISTINCT r FROM #splitters) t;

    -- Find start column
    DECLARE @start_col INT;
    SET @start_col = (
        SELECT p.pos FROM day7.input i
        JOIN #pos p ON p.pos <= LENGTH(i.line)
        WHERE i.line_num = 1 AND SUBSTRING(i.line, p.pos, 1) = 'S'
    );

    DECLARE @max_col INT;
    SET @max_col = (SELECT MAX(LENGTH(line)) FROM day7.input);

    DECLARE @num_srows INT;
    SET @num_srows = (SELECT COUNT(*) FROM #srows);

    -- Active beam positions
    CREATE TABLE #beams (c INT NOT NULL);
    INSERT INTO #beams VALUES (@start_col);

    -- Staging table
    CREATE TABLE #next (c INT NOT NULL);

    DECLARE @splits INT = 0;
    DECLARE @i INT = 1;
    DECLARE @row INT;

    WHILE (@i <= @num_srows) MAX ITERATIONS 200 DO
        SET @row = (SELECT r FROM #srows WHERE seq = @i);

        -- Count splits: beams that land on a splitter
        SET @splits = @splits + (
            SELECT COUNT(*) FROM #beams b
            INNER JOIN #splitters g ON g.r = @row AND g.c = b.c
        );

        -- Compute next beam positions in one INSERT
        TRUNCATE TABLE #next;
        INSERT INTO #next
        SELECT DISTINCT c FROM (
            -- Split left
            SELECT b.c - 1 AS c FROM #beams b
            INNER JOIN #splitters g ON g.r = @row AND g.c = b.c
            UNION ALL
            -- Split right
            SELECT b.c + 1 FROM #beams b
            INNER JOIN #splitters g ON g.r = @row AND g.c = b.c
            UNION ALL
            -- Pass through (no splitter at this position)
            SELECT b.c FROM #beams b
            LEFT JOIN #splitters g ON g.r = @row AND g.c = b.c
            WHERE g.c IS NULL
        ) t
        WHERE c >= 1 AND c <= @max_col;

        -- Swap
        TRUNCATE TABLE #beams;
        INSERT INTO #beams SELECT c FROM #next;

        SET @i = @i + 1;
    END WHILE;

    RETURN SELECT @splits AS answer;

END DATAFLOW;
