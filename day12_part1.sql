-- Advent of Code 2025 - Day 12, Part 1
-- Count regions where total present area <= region area.
-- Heuristic: area check is sufficient for the real puzzle input.
-- Parse shapes and regions from raw input lines.
WITH
-- Shape header lines: "N:" pattern (digit(s) followed by colon, nothing else)
shape_headers AS (
    SELECT line_num,
           CAST(SUBSTRING(line, 1, LENGTH(line) - 1) AS INT) AS shape_id
    FROM day12.input
    WHERE line LIKE '%:'
    AND POSITION('x', line) = 0
    AND TRIM(SUBSTRING(line, 1, LENGTH(line) - 1)) != ''
),
-- Shape grid lines: only '#' and '.' characters
shape_grid AS (
    SELECT i.line_num, i.line,
           (SELECT MAX(h.shape_id) FROM shape_headers h WHERE h.line_num < i.line_num) AS shape_id
    FROM day12.input i
    WHERE REPLACE(REPLACE(i.line, '#', ''), '.', '') = ''
    AND LENGTH(i.line) > 0
),
-- Compute shape areas: count '#' per shape
shapes AS (
    SELECT shape_id,
           SUM(LENGTH(line) - LENGTH(REPLACE(line, '#', ''))) AS area
    FROM shape_grid
    GROUP BY shape_id
),
-- Region lines: "WxH: c0 c1 c2 c3 c4 c5" pattern
regions AS (
    SELECT ROW_NUMBER() OVER (ORDER BY line_num) AS rid,
           CAST(SPLIT_PART(SPLIT_PART(line, ':', 1), 'x', 1) AS INT) AS w,
           CAST(SPLIT_PART(SPLIT_PART(line, ':', 1), 'x', 2) AS INT) AS h,
           CAST(SPLIT_PART(TRIM(SPLIT_PART(line, ':', 2)), ' ', 1) AS INT) AS c0,
           CAST(SPLIT_PART(TRIM(SPLIT_PART(line, ':', 2)), ' ', 2) AS INT) AS c1,
           CAST(SPLIT_PART(TRIM(SPLIT_PART(line, ':', 2)), ' ', 3) AS INT) AS c2,
           CAST(SPLIT_PART(TRIM(SPLIT_PART(line, ':', 2)), ' ', 4) AS INT) AS c3,
           CAST(SPLIT_PART(TRIM(SPLIT_PART(line, ':', 2)), ' ', 5) AS INT) AS c4,
           CAST(SPLIT_PART(TRIM(SPLIT_PART(line, ':', 2)), ' ', 6) AS INT) AS c5
    FROM day12.input
    WHERE POSITION('x', line) > 0
)
SELECT COUNT(*) AS answer
FROM regions r
JOIN shapes s0 ON s0.shape_id = 0
JOIN shapes s1 ON s1.shape_id = 1
JOIN shapes s2 ON s2.shape_id = 2
JOIN shapes s3 ON s3.shape_id = 3
JOIN shapes s4 ON s4.shape_id = 4
JOIN shapes s5 ON s5.shape_id = 5
WHERE r.c0 * s0.area + r.c1 * s1.area + r.c2 * s2.area
    + r.c3 * s3.area + r.c4 * s4.area + r.c5 * s5.area
    <= r.w * r.h;
