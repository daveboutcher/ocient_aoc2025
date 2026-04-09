-- Advent of Code 2025 - Day 5, Part 2
-- Count total unique fresh ingredient IDs across all ranges.
-- Merge overlapping/adjacent ranges, then sum their sizes.
-- Reads from day5.input view.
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
-- Running max of range_end over all rows up to and including current
sorted AS (
    SELECT range_start, range_end,
           MAX(range_end) OVER (ORDER BY range_start, range_end) AS running_max
    FROM ranges
),
-- LAG gives the running max through the PREVIOUS row = max end of all prior ranges
with_prev AS (
    SELECT range_start, range_end,
           LAG(running_max) OVER (ORDER BY range_start, range_end) AS prev_max_end
    FROM sorted
),
-- A new merged group starts when this range doesn't overlap/touch any prior range
flagged AS (
    SELECT range_start, range_end,
           CASE WHEN prev_max_end IS NULL OR range_start > prev_max_end + 1
                THEN 1 ELSE 0 END AS new_group
    FROM with_prev
),
-- Assign group IDs via prefix sum of flags
grouped AS (
    SELECT range_start, range_end,
           SUM(new_group) OVER (ORDER BY range_start, range_end) AS grp
    FROM flagged
),
-- Each merged group spans min(start) to max(end)
merged AS (
    SELECT MAX(range_end) - MIN(range_start) + 1 AS range_size
    FROM grouped
    GROUP BY grp
)
SELECT SUM(range_size) AS answer FROM merged;
