-- Advent of Code 2025 - Day 4, Part 1
-- Count paper rolls (@) with fewer than 4 adjacent rolls in 8 neighbors.
WITH digits AS (
    SELECT 0 AS v UNION ALL SELECT 1 UNION ALL SELECT 2 UNION ALL SELECT 3 UNION ALL SELECT 4
    UNION ALL SELECT 5 UNION ALL SELECT 6 UNION ALL SELECT 7 UNION ALL SELECT 8 UNION ALL SELECT 9
),
positions AS (
    SELECT a.v * 100 + b.v * 10 + c.v + 1 AS pos
    FROM digits a, digits b, digits c
),
rolls AS (
    SELECT i.line_num AS r, p.pos AS c
    FROM day4.input i
    JOIN positions p ON p.pos <= LENGTH(i.line)
    WHERE SUBSTRING(i.line, p.pos, 1) = '@'
),
adj_counts AS (
    SELECT a.r, a.c, COUNT(b.r) AS cnt
    FROM rolls a
    LEFT JOIN rolls b ON b.r BETWEEN a.r - 1 AND a.r + 1
                     AND b.c BETWEEN a.c - 1 AND a.c + 1
                     AND NOT (b.r = a.r AND b.c = a.c)
    GROUP BY a.r, a.c
)
SELECT COUNT(*) AS answer
FROM adj_counts
WHERE cnt < 4;
