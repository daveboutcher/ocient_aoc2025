-- Advent of Code 2025 - Day 1, Part 1
-- Dial starts at 50, range 0-99 (wraps). L=left(subtract), R=right(add).
-- Answer: number of times the dial lands on 0 after a rotation.
-- Reads from day1.input view (point it at input_test or input_real).
WITH parsed AS (
    SELECT
        line_num,
        CASE WHEN SUBSTRING(line, 1, 1) = 'R'
             THEN CAST(SUBSTRING(line, 2) AS INT)
             ELSE -CAST(SUBSTRING(line, 2) AS INT)
        END AS delta
    FROM day1.input
)
SELECT COUNT(*) AS answer
FROM (
    SELECT PMOD(50 + SUM(delta) OVER (ORDER BY line_num), 100) AS pos
    FROM parsed
) t
WHERE pos = 0;
