-- Advent of Code 2025 - Day 6, Part 1
-- Parse a vertical-column math worksheet. Numbers stacked vertically
-- in column groups (separated by all-space columns), operator at bottom.
-- Compute each problem's result and return the grand total.
-- Reads from day6.input view.
WITH
-- Generate column positions 1..10000
d AS (SELECT 0 AS v UNION ALL SELECT 1 UNION ALL SELECT 2 UNION ALL SELECT 3
      UNION ALL SELECT 4 UNION ALL SELECT 5 UNION ALL SELECT 6
      UNION ALL SELECT 7 UNION ALL SELECT 8 UNION ALL SELECT 9),
pos AS (
    SELECT a.v * 1000 + b.v * 100 + c.v * 10 + d.v + 1 AS p
    FROM d a, d b, d c, d d
    WHERE a.v * 1000 + b.v * 100 + c.v * 10 + d.v + 1 <= 10000
),
-- Expand grid into (row, col, char) triples
chars AS (
    SELECT i.line_num AS r, p.p AS c,
           SUBSTRING(i.line, p.p, 1) AS ch
    FROM day6.input i
    JOIN pos p ON p.p <= LENGTH(i.line)
),
-- Find non-separator columns (any row has non-space at this column)
non_sep_cols AS (
    SELECT DISTINCT c FROM chars WHERE ch != ' '
),
-- Assign group IDs using island technique:
-- contiguous column positions get same group
col_groups AS (
    SELECT c,
           DENSE_RANK() OVER (ORDER BY c - rn) AS grp
    FROM (
        SELECT c, ROW_NUMBER() OVER (ORDER BY c) AS rn
        FROM non_sep_cols
    ) t
),
-- For each (group, row), concatenate chars into cell value and TRIM
cells AS (
    SELECT cg.grp, ch.r,
           TRIM(STRING_AGG(ch.ch, '' ORDER BY ch.c)) AS val
    FROM chars ch
    JOIN col_groups cg ON cg.c = ch.c
    GROUP BY cg.grp, ch.r
),
-- Operator row is the last row
op_row AS (
    SELECT MAX(line_num) AS rn FROM day6.input
),
-- Extract operators per group
ops AS (
    SELECT c.grp, c.val AS op
    FROM cells c, op_row o
    WHERE c.r = o.rn
),
-- Extract numbers (rows before operator row, non-empty trimmed values)
nums AS (
    SELECT c.grp, CAST(c.val AS BIGINT) AS num
    FROM cells c, op_row o
    WHERE c.r < o.rn AND c.val != ''
),
-- Compute both sum and product for each group
group_results AS (
    SELECT n.grp,
           SUM(n.num) AS sum_val,
           CAST(ROUND(EXP(SUM(LN(CAST(n.num AS DOUBLE))))) AS BIGINT) AS prod_val
    FROM nums n
    GROUP BY n.grp
)
-- Pick result based on operator and sum all
SELECT SUM(
    CASE WHEN o.op = '+' THEN g.sum_val
         WHEN o.op = '*' THEN g.prod_val
    END
) AS answer
FROM ops o
JOIN group_results g ON g.grp = o.grp;
