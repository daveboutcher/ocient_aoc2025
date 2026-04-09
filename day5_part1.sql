-- Advent of Code 2025 - Day 5, Part 1
-- Count how many available ingredient IDs are fresh (fall into any range).
-- Reads from day5.input view (point at input_test or input_real).
WITH
separator AS (
    SELECT MIN(line_num) AS sep_line
    FROM day5.input
    WHERE TRIM(line) = ''
),
ranges AS (
    SELECT
        CAST(SUBSTRING(i.line, 1, POSITION('-', i.line) - 1) AS BIGINT) AS range_start,
        CAST(SUBSTRING(i.line, POSITION('-', i.line) + 1) AS BIGINT) AS range_end
    FROM day5.input i, separator s
    WHERE i.line_num < s.sep_line
    AND TRIM(i.line) != ''
),
ingredients AS (
    SELECT CAST(TRIM(i.line) AS BIGINT) AS id
    FROM day5.input i, separator s
    WHERE i.line_num > s.sep_line
    AND TRIM(i.line) != ''
)
SELECT COUNT(*) AS answer
FROM ingredients ing
WHERE EXISTS (
    SELECT 1 FROM ranges r
    WHERE ing.id BETWEEN r.range_start AND r.range_end
);
