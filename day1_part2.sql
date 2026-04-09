-- Advent of Code 2025 - Day 1, Part 2
-- Count every time the dial passes through 0 during any rotation,
-- not just where it ends up.
--
-- Approach: use a window function to compute the cumulative position
-- before each line, then a closed-form formula for
-- zero-crossings per line:
--   R: (prev_pos + dist) / 100  (integer division)
--   L: (dist - effective_pos + 100) / 100
--      where effective_pos = prev_pos if prev_pos > 0, else 100
WITH parsed AS (
    SELECT
        line_num,
        SUBSTRING(line, 1, 1) AS dir,
        CAST(SUBSTRING(line, 2) AS INT) AS dist,
        CASE WHEN SUBSTRING(line, 1, 1) = 'R'
             THEN CAST(SUBSTRING(line, 2) AS INT)
             ELSE -CAST(SUBSTRING(line, 2) AS INT)
        END AS delta
    FROM day1.input
),
with_pos AS (
    SELECT
        dir,
        dist,
        PMOD(
            50 + COALESCE(
                SUM(delta) OVER (ORDER BY line_num ROWS BETWEEN UNBOUNDED PRECEDING AND 1 PRECEDING),
                0
            ),
            100
        ) AS prev_pos
    FROM parsed
)
SELECT SUM(
    CASE
        WHEN dir = 'R' THEN (prev_pos + dist) / 100
        ELSE (dist - CASE WHEN prev_pos > 0 THEN prev_pos ELSE 100 END + 100) / 100
    END
) AS answer
FROM with_pos;
