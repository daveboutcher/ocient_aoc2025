-- Advent of Code 2025 - Day 8, Part 1
-- Junction boxes in 3D space. Connect 1000 closest pairs.
-- Find connected components, multiply sizes of 3 largest.
-- Uses label propagation with pointer jumping for components.
BEGIN QUERY DATAFLOW

    -- Parse nodes: (id, x, y, z)
    CREATE TABLE #nodes (id INT NOT NULL, x BIGINT NOT NULL, y BIGINT NOT NULL, z BIGINT NOT NULL);
    INSERT INTO #nodes
    SELECT line_num,
           CAST(SPLIT_PART(line, ',', 1) AS BIGINT),
           CAST(SPLIT_PART(line, ',', 2) AS BIGINT),
           CAST(SPLIT_PART(line, ',', 3) AS BIGINT)
    FROM day8.input;

    -- Top 1000 closest pairs as edges
    -- Use squared distance (avoids sqrt, preserves ordering)
    CREATE TABLE #edges (a INT NOT NULL, b INT NOT NULL);
    INSERT INTO #edges
    SELECT id1, id2 FROM (
        SELECT a.id AS id1, b.id AS id2,
               ROW_NUMBER() OVER (ORDER BY
                   (a.x-b.x)*(a.x-b.x) + (a.y-b.y)*(a.y-b.y) + (a.z-b.z)*(a.z-b.z),
                   a.id, b.id) AS rn
        FROM #nodes a
        JOIN #nodes b ON a.id < b.id
    ) t
    WHERE rn <= 1000;

    -- Connected components: label propagation + pointer jumping
    CREATE TABLE #labels (id INT NOT NULL, lbl INT NOT NULL);
    INSERT INTO #labels SELECT id, id FROM #nodes;

    CREATE TABLE #next (id INT NOT NULL, lbl INT NOT NULL);
    DECLARE @changed INT = 1;

    WHILE (@changed > 0) MAX ITERATIONS 50 DO
        -- Propagate min label from neighbors + pointer jump
        TRUNCATE TABLE #next;
        INSERT INTO #next
        SELECT id, MIN(lbl) AS lbl FROM (
            -- Own label
            SELECT l.id, l.lbl FROM #labels l
            UNION ALL
            -- Neighbor labels via edges (direction a->b)
            SELECT e.a AS id, ln.lbl FROM #edges e JOIN #labels ln ON ln.id = e.b
            UNION ALL
            -- Neighbor labels via edges (direction b->a)
            SELECT e.b AS id, ln.lbl FROM #edges e JOIN #labels ln ON ln.id = e.a
            UNION ALL
            -- Pointer jumping: label of my label
            SELECT l.id, ll.lbl FROM #labels l JOIN #labels ll ON ll.id = l.lbl
        ) t
        GROUP BY id;

        SET @changed = (
            SELECT COUNT(*) FROM #labels a
            JOIN #next b ON a.id = b.id
            WHERE a.lbl != b.lbl
        );

        TRUNCATE TABLE #labels;
        INSERT INTO #labels SELECT id, lbl FROM #next;
    END WHILE;

    -- Component sizes, multiply top 3
    RETURN SELECT
        MAX(CASE WHEN rn = 1 THEN sz END) *
        MAX(CASE WHEN rn = 2 THEN sz END) *
        MAX(CASE WHEN rn = 3 THEN sz END) AS answer
    FROM (
        SELECT sz, ROW_NUMBER() OVER (ORDER BY sz DESC) AS rn
        FROM (SELECT COUNT(*) AS sz FROM #labels GROUP BY lbl) t
    ) t2
    WHERE rn <= 3;

END DATAFLOW;
