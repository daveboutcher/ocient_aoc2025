-- Advent of Code 2025 - Day 8, Part 2
-- Keep connecting closest pairs until all form one circuit.
-- Answer = x1 * x2 of the edge that completes connectivity.
-- The MST bottleneck is the last edge needed: the most isolated
-- node's nearest-neighbor edge.
WITH nodes AS (
    SELECT line_num AS id,
           CAST(SPLIT_PART(line, ',', 1) AS BIGINT) AS x,
           CAST(SPLIT_PART(line, ',', 2) AS BIGINT) AS y,
           CAST(SPLIT_PART(line, ',', 3) AS BIGINT) AS z
    FROM day8.input
),
-- For each node, find its nearest-neighbor squared distance
nn AS (
    SELECT a.id AS nid,
           MIN((a.x-b.x)*(a.x-b.x)+(a.y-b.y)*(a.y-b.y)+(a.z-b.z)*(a.z-b.z)) AS min_dist_sq
    FROM nodes a
    JOIN nodes b ON a.id != b.id
    GROUP BY a.id
),
-- The most isolated node: farthest nearest neighbor
most_isolated AS (
    SELECT nid, min_dist_sq
    FROM nn
    ORDER BY min_dist_sq DESC
    LIMIT 1
),
-- Find the specific NN edge for this node
answer_edge AS (
    SELECT a.x AS ax, b.x AS bx
    FROM nodes a
    JOIN nodes b ON a.id != b.id
    JOIN most_isolated m ON m.nid = a.id
    WHERE (a.x-b.x)*(a.x-b.x)+(a.y-b.y)*(a.y-b.y)+(a.z-b.z)*(a.z-b.z) = m.min_dist_sq
    LIMIT 1
)
SELECT ax * bx AS answer FROM answer_edge;
