-- Advent of Code 2025 - Day 3, Part 2
-- Pick exactly 12 batteries per bank to maximize a 12-digit joltage.
-- Greedy: for each pick, choose the max digit in the valid window
-- (ensuring enough remain), leftmost on ties. 12-iteration loop.
BEGIN QUERY DATAFLOW

    -- Generate positions 1..1000
    CREATE TABLE #pos (pos INT NOT NULL);
    INSERT INTO #pos
    SELECT a.v * 100 + b.v * 10 + c.v + 1
    FROM (SELECT 0 AS v UNION ALL SELECT 1 UNION ALL SELECT 2 UNION ALL SELECT 3 UNION ALL SELECT 4 UNION ALL SELECT 5 UNION ALL SELECT 6 UNION ALL SELECT 7 UNION ALL SELECT 8 UNION ALL SELECT 9) a,
         (SELECT 0 AS v UNION ALL SELECT 1 UNION ALL SELECT 2 UNION ALL SELECT 3 UNION ALL SELECT 4 UNION ALL SELECT 5 UNION ALL SELECT 6 UNION ALL SELECT 7 UNION ALL SELECT 8 UNION ALL SELECT 9) b,
         (SELECT 0 AS v UNION ALL SELECT 1 UNION ALL SELECT 2 UNION ALL SELECT 3 UNION ALL SELECT 4 UNION ALL SELECT 5 UNION ALL SELECT 6 UNION ALL SELECT 7 UNION ALL SELECT 8 UNION ALL SELECT 9) c;

    -- Expand banks into (line_num, pos, digit)
    CREATE TABLE #chars (line_num INT NOT NULL, pos INT NOT NULL, digit INT NOT NULL);
    INSERT INTO #chars
    SELECT i.line_num, p.pos, CAST(SUBSTRING(i.line, p.pos, 1) AS INT)
    FROM day3.input i
    JOIN #pos p ON p.pos <= LENGTH(i.line);

    -- Precompute bank lengths
    CREATE TABLE #banks (line_num INT NOT NULL, bank_len INT NOT NULL);
    INSERT INTO #banks
    SELECT line_num, MAX(pos) FROM #chars GROUP BY line_num;

    -- State: last chosen position and accumulated value per bank
    CREATE TABLE #state (line_num INT NOT NULL, last_pos INT NOT NULL, value BIGINT NOT NULL);
    INSERT INTO #state SELECT line_num, 0, CAST(0 AS BIGINT) FROM #banks;

    -- Staging table for state updates
    CREATE TABLE #next (line_num INT NOT NULL, last_pos INT NOT NULL, value BIGINT NOT NULL);

    DECLARE @pick INT = 1;
    WHILE (@pick <= 12) MAX ITERATIONS 12 DO
        TRUNCATE TABLE #next;
        INSERT INTO #next
        SELECT s.line_num,
               t.chosen_pos,
               s.value * 10 + CAST(t.chosen_digit AS BIGINT)
        FROM #state s
        JOIN (
            SELECT sub.line_num, MIN(sub.pos) AS chosen_pos, MAX(sub.digit) AS chosen_digit
            FROM (
                SELECT c.line_num, c.pos, c.digit,
                       MAX(c.digit) OVER (PARTITION BY c.line_num) AS max_d
                FROM #chars c
                JOIN #state st ON c.line_num = st.line_num
                JOIN #banks b ON c.line_num = b.line_num
                WHERE c.pos > st.last_pos
                  AND c.pos <= b.bank_len - (12 - @pick)
            ) sub
            WHERE sub.digit = sub.max_d
            GROUP BY sub.line_num
        ) t ON s.line_num = t.line_num;

        TRUNCATE TABLE #state;
        INSERT INTO #state SELECT * FROM #next;

        SET @pick = @pick + 1;
    END WHILE;

    RETURN SELECT SUM(value) AS answer FROM #state;

END DATAFLOW;
