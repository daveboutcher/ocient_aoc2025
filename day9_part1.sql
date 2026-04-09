-- Advent of Code 2025 - Day 9, Part 1
-- Find largest rectangle area using any two red tiles as opposite corners.
-- Area = |x1-x2| * |y1-y2| for all pairs; take maximum.
WITH tiles AS (
    SELECT line_num AS id,
           CAST(SPLIT_PART(line, ',', 1) AS BIGINT) AS x,
           CAST(SPLIT_PART(line, ',', 2) AS BIGINT) AS y
    FROM day9.input
)
SELECT MAX((ABS(a.x - b.x) + 1) * (ABS(a.y - b.y) + 1)) AS answer
FROM tiles a
JOIN tiles b ON a.id < b.id;
