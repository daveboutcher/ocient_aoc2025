-- Advent of Code 2025 - Day 11, Part 1
-- Count all paths from 'you' to 'out' in a directed graph.
-- Backward DP: paths_to_out(out)=1, paths_to_out(v)=SUM(paths_to_out(w)) for successors w.
BEGIN QUERY DATAFLOW
    -- Parse edges from raw input: "source: target1 target2 ..."
    CREATE TABLE #edges (source VARCHAR(8) NOT NULL, target VARCHAR(8) NOT NULL);
    INSERT INTO #edges
    SELECT TRIM(SPLIT_PART(i.line, ':', 1)),
           SPLIT_PART(TRIM(SPLIT_PART(i.line, ':', 2)), ' ', n.n)
    FROM day11.input i
    CROSS JOIN (SELECT 1 AS n UNION ALL SELECT 2 UNION ALL SELECT 3 UNION ALL SELECT 4
                UNION ALL SELECT 5 UNION ALL SELECT 6 UNION ALL SELECT 7 UNION ALL SELECT 8
                UNION ALL SELECT 9 UNION ALL SELECT 10) n
    WHERE SPLIT_PART(TRIM(SPLIT_PART(i.line, ':', 2)), ' ', n.n) != '';

    -- Precompute outdegree of each source node
    CREATE TABLE #degree (nname VARCHAR(8) NOT NULL, outdeg INT NOT NULL);
    INSERT INTO #degree
    SELECT source, CAST(COUNT(*) AS INT) FROM #edges GROUP BY source;

    -- State: resolved nodes with their path count to 'out'
    CREATE TABLE #state (nname VARCHAR(8) NOT NULL, paths BIGINT NOT NULL);

    -- Initialize: 'out' has 1 path to itself
    INSERT INTO #state VALUES ('out', 1);

    -- Also initialize other sink nodes (appear as target but never as source) with 0
    INSERT INTO #state
    SELECT DISTINCT e.target, 0
    FROM #edges e
    WHERE e.target != 'out'
    AND NOT EXISTS (SELECT 1 FROM #edges e2 WHERE e2.source = e.target);

    -- Iteratively resolve nodes whose ALL successors are in #state
    DECLARE @done INT = 0;
    WHILE (@done = 0) DO
        INSERT INTO #state
        SELECT e.source, SUM(s.paths)
        FROM #edges e
        JOIN #state s ON s.nname = e.target
        JOIN #degree d ON d.nname = e.source
        WHERE e.source NOT IN (SELECT nname FROM #state)
        GROUP BY e.source, d.outdeg
        HAVING CAST(COUNT(*) AS INT) = d.outdeg;

        SET @done = (SELECT COUNT(*) FROM #state WHERE nname = 'you');
    END WHILE;

    RETURN SELECT paths AS answer FROM #state WHERE nname = 'you';
END DATAFLOW;
