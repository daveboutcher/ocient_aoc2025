-- Advent of Code 2025 - Day 6, Part 2
-- Same grid as Part 1, but read "cephalopod-style": transpose within
-- each column group. Each original COLUMN's digits (top-to-bottom)
-- form a number, rather than each ROW. Operators from the last row.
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
-- Assign group IDs using island technique
col_groups AS (
    SELECT c,
           DENSE_RANK() OVER (ORDER BY c - rn) AS grp
    FROM (
        SELECT c, ROW_NUMBER() OVER (ORDER BY c) AS rn
        FROM non_sep_cols
    ) t
),
-- Operator row number
op_row AS (
    SELECT MAX(line_num) AS rn FROM day6.input
),
-- TRANSPOSED cells: for each (group, col), join digits across rows
-- into a number string (excluding operator row)
cells AS (
    SELECT cg.grp, ch.c,
           TRIM(STRING_AGG(ch.ch, '' ORDER BY ch.r)) AS val
    FROM chars ch
    JOIN col_groups cg ON cg.c = ch.c
    CROSS JOIN op_row o
    WHERE ch.r < o.rn
    GROUP BY cg.grp, ch.c
),
-- Extract operators: non-space char from last row per group
ops AS (
    SELECT cg.grp,
           MAX(CASE WHEN ch.ch != ' ' THEN ch.ch END) AS op
    FROM chars ch
    JOIN col_groups cg ON cg.c = ch.c
    CROSS JOIN op_row o
    WHERE ch.r = o.rn
    GROUP BY cg.grp
),
-- Parse non-empty cells as numbers
nums AS (
    SELECT c.grp, CAST(c.val AS BIGINT) AS num
    FROM cells c
    WHERE c.val != '' AND c.val IS NOT NULL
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
