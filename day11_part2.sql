-- Advent of Code 2025 - Day 11, Part 2
-- Count paths from 'svr' to 'out' that visit both 'dac' and 'fft'.
-- Since DAG: answer = paths(svr->dac)*paths(dac->fft)*paths(fft->out)
--                    + paths(svr->fft)*paths(fft->dac)*paths(dac->out)
-- Compute paths-to-X for X in {out, dac, fft} using backward DP.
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

    -- All sink nodes (no outgoing edges)
    CREATE TABLE #sinks (nname VARCHAR(8) NOT NULL);
    INSERT INTO #sinks
    SELECT DISTINCT e.target
    FROM #edges e
    WHERE NOT EXISTS (SELECT 1 FROM #edges e2 WHERE e2.source = e.target);

    -- ============ Paths to 'out' ============
    CREATE TABLE #to_out (nname VARCHAR(8) NOT NULL, paths BIGINT NOT NULL);
    INSERT INTO #to_out VALUES ('out', 1);
    INSERT INTO #to_out
    SELECT s.nname, 0 FROM #sinks s WHERE s.nname != 'out'
    AND NOT EXISTS (SELECT 1 FROM #to_out t WHERE t.nname = s.nname);

    DECLARE @done INT = 0;
    WHILE (@done = 0) MAX ITERATIONS 1000 DO
        INSERT INTO #to_out
        SELECT e.source, SUM(s.paths)
        FROM #edges e
        JOIN #to_out s ON s.nname = e.target
        JOIN #degree d ON d.nname = e.source
        WHERE e.source NOT IN (SELECT nname FROM #to_out)
        GROUP BY e.source, d.outdeg
        HAVING CAST(COUNT(*) AS INT) = d.outdeg;

        SET @done = (SELECT COUNT(*) FROM #to_out WHERE nname = 'svr');
    END WHILE;

    -- ============ Paths to 'dac' ============
    CREATE TABLE #to_dac (nname VARCHAR(8) NOT NULL, paths BIGINT NOT NULL);
    INSERT INTO #to_dac VALUES ('dac', 1);
    INSERT INTO #to_dac
    SELECT s.nname, 0 FROM #sinks s WHERE s.nname != 'dac'
    AND NOT EXISTS (SELECT 1 FROM #to_dac t WHERE t.nname = s.nname);
    -- Also add nodes that can't reach 'dac': all other named targets not in sink
    -- We only need svr and fft, so resolve until both are found
    SET @done = 0;
    WHILE (@done = 0) MAX ITERATIONS 1000 DO
        INSERT INTO #to_dac
        SELECT e.source, SUM(s.paths)
        FROM #edges e
        JOIN #to_dac s ON s.nname = e.target
        JOIN #degree d ON d.nname = e.source
        WHERE e.source NOT IN (SELECT nname FROM #to_dac)
        GROUP BY e.source, d.outdeg
        HAVING CAST(COUNT(*) AS INT) = d.outdeg;

        SET @done = (SELECT CAST(MIN(c) AS INT) FROM (
            SELECT COUNT(*) AS c FROM #to_dac WHERE nname = 'svr'
            UNION ALL
            SELECT COUNT(*) AS c FROM #to_dac WHERE nname = 'fft'
        ) t);
    END WHILE;

    -- ============ Paths to 'fft' ============
    CREATE TABLE #to_fft (nname VARCHAR(8) NOT NULL, paths BIGINT NOT NULL);
    INSERT INTO #to_fft VALUES ('fft', 1);
    INSERT INTO #to_fft
    SELECT s.nname, 0 FROM #sinks s WHERE s.nname != 'fft'
    AND NOT EXISTS (SELECT 1 FROM #to_fft t WHERE t.nname = s.nname);

    SET @done = 0;
    WHILE (@done = 0) MAX ITERATIONS 1000 DO
        INSERT INTO #to_fft
        SELECT e.source, SUM(s.paths)
        FROM #edges e
        JOIN #to_fft s ON s.nname = e.target
        JOIN #degree d ON d.nname = e.source
        WHERE e.source NOT IN (SELECT nname FROM #to_fft)
        GROUP BY e.source, d.outdeg
        HAVING CAST(COUNT(*) AS INT) = d.outdeg;

        SET @done = (SELECT CAST(MIN(c) AS INT) FROM (
            SELECT COUNT(*) AS c FROM #to_fft WHERE nname = 'svr'
            UNION ALL
            SELECT COUNT(*) AS c FROM #to_fft WHERE nname = 'dac'
        ) t);
    END WHILE;

    -- Compute the answer
    RETURN SELECT
        (SELECT paths FROM #to_dac WHERE nname = 'svr')
      * (SELECT paths FROM #to_fft WHERE nname = 'dac')
      * (SELECT paths FROM #to_out WHERE nname = 'fft')
      + (SELECT paths FROM #to_fft WHERE nname = 'svr')
      * (SELECT paths FROM #to_dac WHERE nname = 'fft')
      * (SELECT paths FROM #to_out WHERE nname = 'dac')
    AS answer;
END DATAFLOW;
