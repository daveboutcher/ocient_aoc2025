-- Advent of Code 2025 - Day 9, Part 2
-- Largest rectangle (using two red tiles as corners) that fits
-- entirely inside the closed polygon formed by the tile perimeter.
WITH
tiles AS (
    SELECT line_num AS id,
           CAST(SPLIT_PART(line, ',', 1) AS BIGINT) AS x,
           CAST(SPLIT_PART(line, ',', 2) AS BIGINT) AS y
    FROM day9.input
),
num_tiles AS (SELECT COUNT(*) AS n FROM tiles),
-- Perimeter edges: consecutive tiles in input order, wrapping last->first
edges AS (
    SELECT t1.x AS x1, t1.y AS y1, t2.x AS x2, t2.y AS y2
    FROM tiles t1
    JOIN tiles t2 ON t2.id = CASE WHEN t1.id = (SELECT n FROM num_tiles) THEN 1 ELSE t1.id + 1 END
),
-- Horizontal segments of the perimeter
h_segs AS (
    SELECT y1 AS y, LEAST(x1, x2) AS x_lo, GREATEST(x1, x2) AS x_hi
    FROM edges WHERE y1 = y2
),
-- Vertical segments of the perimeter
v_segs AS (
    SELECT x1 AS x, LEAST(y1, y2) AS y_lo, GREATEST(y1, y2) AS y_hi
    FROM edges WHERE x1 = x2
),
-- All candidate rectangles from pairs of tiles (non-degenerate only)
rects AS (
    SELECT a.id AS aid, b.id AS bid,
           LEAST(a.x, b.x) AS xl, GREATEST(a.x, b.x) AS xr,
           LEAST(a.y, b.y) AS yb, GREATEST(a.y, b.y) AS yt,
           (ABS(a.x - b.x) + 1) * (ABS(a.y - b.y) + 1) AS area
    FROM tiles a
    JOIN tiles b ON a.id < b.id
    WHERE a.x != b.x AND a.y != b.y
),
-- Filter out rectangles where a perimeter segment crosses the interior
valid_rects AS (
    SELECT r.*
    FROM rects r
    WHERE NOT EXISTS (
        SELECT 1 FROM h_segs h
        WHERE h.y > r.yb AND h.y < r.yt
        AND h.x_lo < r.xr AND h.x_hi > r.xl
    )
    AND NOT EXISTS (
        SELECT 1 FROM v_segs v
        WHERE v.x > r.xl AND v.x < r.xr
        AND v.y_lo < r.yt AND v.y_hi > r.yb
    )
),
-- Ray casting: count vertical segment crossings from center rightward
-- Center = ((xl+xr)/2.0, (yb+yt)/2.0); odd crossings = inside
inside_rects AS (
    SELECT r.area,
           (SELECT COUNT(*) FROM v_segs v
            WHERE CAST(v.x AS DOUBLE) > (CAST(r.xl AS DOUBLE) + CAST(r.xr AS DOUBLE)) / 2.0
            AND CAST(v.y_lo AS DOUBLE) < (CAST(r.yb AS DOUBLE) + CAST(r.yt AS DOUBLE)) / 2.0
            AND CAST(v.y_hi AS DOUBLE) > (CAST(r.yb AS DOUBLE) + CAST(r.yt AS DOUBLE)) / 2.0
           ) AS crossings
    FROM valid_rects r
)
SELECT MAX(area) AS answer
FROM inside_rects
WHERE crossings % 2 = 1;
