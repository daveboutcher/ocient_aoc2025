-- Advent of Code 2025 - Day 3, Part 1
-- Pick 2 batteries per bank to maximize a 2-digit joltage. Sum the maxima.
-- Approach: for each character position, compute the max prior digit
-- via a window function. Then MAX(max_prefix * 10 + digit) per bank.
WITH digits AS (
    SELECT 0 AS v UNION ALL SELECT 1 UNION ALL SELECT 2 UNION ALL SELECT 3 UNION ALL SELECT 4
    UNION ALL SELECT 5 UNION ALL SELECT 6 UNION ALL SELECT 7 UNION ALL SELECT 8 UNION ALL SELECT 9
),
positions AS (
    SELECT a.v * 100 + b.v * 10 + c.v + 1 AS pos
    FROM digits a, digits b, digits c
),
chars AS (
    SELECT
        i.line_num,
        p.pos,
        CAST(SUBSTRING(i.line, p.pos, 1) AS INT) AS digit
    FROM day3.input i
    JOIN positions p ON p.pos <= LENGTH(i.line)
),
with_prefix AS (
    SELECT
        line_num,
        digit,
        MAX(digit) OVER (
            PARTITION BY line_num ORDER BY pos
            ROWS BETWEEN UNBOUNDED PRECEDING AND 1 PRECEDING
        ) AS max_prefix
    FROM chars
)
SELECT SUM(max_joltage) AS answer
FROM (
    SELECT line_num, MAX(max_prefix * 10 + digit) AS max_joltage
    FROM with_prefix
    WHERE max_prefix IS NOT NULL
    GROUP BY line_num
) t;
