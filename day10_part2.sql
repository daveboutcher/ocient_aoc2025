-- Advent of Code 2025 - Day 10, Part 2
-- Joltage: each button press increments affected positions.
-- Reach target joltage values with minimum total presses.
-- Uses recursive halving: at each depth d, choose a button combo (cost * 2^d presses),
-- subtract effects, halve remaining targets. Repeat until all zeros.
--
-- NOTE: This solver is computationally intensive. The recursive halving state-space
-- search with variable-length target vectors per machine is at the edge of what
-- SQL dataflows can express. If this proves too slow, a companion Python solver
-- (day10_solve_p2.py) can pre-compute p2_answers.
BEGIN QUERY DATAFLOW

    -- ====== Parse input ======
    CREATE TABLE #pos (p INT NOT NULL);
    INSERT INTO #pos VALUES (0),(1),(2),(3),(4),(5),(6),(7),(8),(9),
                             (10),(11),(12),(13),(14),(15),(16),(17),(18),(19),(20);
    CREATE TABLE #bidx (bi INT NOT NULL);
    INSERT INTO #bidx VALUES (1),(2),(3),(4),(5),(6),(7),(8),(9),(10),(11),(12),(13);
    CREATE TABLE #ipos (ip INT NOT NULL);
    INSERT INTO #ipos VALUES (1),(2),(3),(4),(5),(6),(7),(8),(9),(10),
                              (11),(12),(13),(14),(15),(16),(17),(18),(19),(20);

    CREATE TABLE #raw (id INT NOT NULL, target_str VARCHAR NOT NULL, num_buttons INT NOT NULL, line VARCHAR NOT NULL);
    INSERT INTO #raw
    SELECT line_num,
           SUBSTRING(line, POSITION('[', line) + 1,
                     POSITION(']', line) - POSITION('[', line) - 1),
           LENGTH(line) - LENGTH(REPLACE(line, '(', '')),
           line
    FROM day10.input;

    -- ====== Parse joltage targets from {v0,v1,...} ======
    CREATE TABLE #joltages (mid INT NOT NULL, p INT NOT NULL, target INT NOT NULL);
    INSERT INTO #joltages
    SELECT r.id, ip.ip - 1,
           CAST(SPLIT_PART(
               SPLIT_PART(SPLIT_PART(r.line, '{', 2), '}', 1),
               ',', ip.ip) AS INT)
    FROM #raw r
    CROSS JOIN #ipos ip
    WHERE SPLIT_PART(
               SPLIT_PART(SPLIT_PART(r.line, '{', 2), '}', 1),
               ',', ip.ip) != '';

    -- Pivot targets into fixed 7-column layout
    CREATE TABLE #targets (mid INT NOT NULL, num_pos INT NOT NULL,
                           t0 INT NOT NULL, t1 INT NOT NULL, t2 INT NOT NULL,
                           t3 INT NOT NULL, t4 INT NOT NULL, t5 INT NOT NULL,
                           t6 INT NOT NULL);
    INSERT INTO #targets
    SELECT mid, CAST(COUNT(*) AS INT),
           CAST(MAX(CASE WHEN p = 0 THEN target ELSE 0 END) AS INT),
           CAST(MAX(CASE WHEN p = 1 THEN target ELSE 0 END) AS INT),
           CAST(MAX(CASE WHEN p = 2 THEN target ELSE 0 END) AS INT),
           CAST(MAX(CASE WHEN p = 3 THEN target ELSE 0 END) AS INT),
           CAST(MAX(CASE WHEN p = 4 THEN target ELSE 0 END) AS INT),
           CAST(MAX(CASE WHEN p = 5 THEN target ELSE 0 END) AS INT),
           CAST(MAX(CASE WHEN p = 6 THEN target ELSE 0 END) AS INT)
    FROM #joltages
    GROUP BY mid;

    -- ====== Button effect computation ======
    -- For each button, which positions it increments (stored as bitmask in #buttons)
    CREATE TABLE #buttons (machine_id INT NOT NULL, button_idx INT NOT NULL, toggle_mask BIGINT NOT NULL);
    INSERT INTO #buttons
    SELECT r.id, bi.bi - 1,
           SUM(LEFT_SHIFT(CAST(1 AS BIGINT),
               CAST(SPLIT_PART(
                   SPLIT_PART(SPLIT_PART(r.line, '(', bi.bi + 1), ')', 1),
                   ',', ip.ip) AS INT)))
    FROM #raw r
    CROSS JOIN #bidx bi
    CROSS JOIN #ipos ip
    WHERE bi.bi <= r.num_buttons
      AND SPLIT_PART(SPLIT_PART(SPLIT_PART(r.line, '(', bi.bi + 1), ')', 1), ',', ip.ip) != ''
    GROUP BY r.id, bi.bi;

    -- Generate subset numbers 0..8191 for button combos
    CREATE TABLE #subs (n INT NOT NULL);
    INSERT INTO #subs
    SELECT t1.v*4096 + t2.v*2048 + t3.v*1024 + t4.v*512 + t5.v*256
         + t6.v*128 + t7.v*64 + t8.v*32 + t9.v*16 + t10.v*8
         + t11.v*4 + t12.v*2 + t13.v
    FROM (SELECT 0 AS v UNION ALL SELECT 1) t1, (SELECT 0 AS v UNION ALL SELECT 1) t2,
         (SELECT 0 AS v UNION ALL SELECT 1) t3, (SELECT 0 AS v UNION ALL SELECT 1) t4,
         (SELECT 0 AS v UNION ALL SELECT 1) t5, (SELECT 0 AS v UNION ALL SELECT 1) t6,
         (SELECT 0 AS v UNION ALL SELECT 1) t7, (SELECT 0 AS v UNION ALL SELECT 1) t8,
         (SELECT 0 AS v UNION ALL SELECT 1) t9, (SELECT 0 AS v UNION ALL SELECT 1) t10,
         (SELECT 0 AS v UNION ALL SELECT 1) t11, (SELECT 0 AS v UNION ALL SELECT 1) t12,
         (SELECT 0 AS v UNION ALL SELECT 1) t13;

    -- Compute combo effects: for each (machine, combo), the effect on each position
    -- and the combo cost (popcount)
    -- effect_p = number of pressed buttons that include position p
    CREATE TABLE #combo_effects (
        mid INT NOT NULL, n INT NOT NULL, cost INT NOT NULL,
        e0 INT NOT NULL, e1 INT NOT NULL, e2 INT NOT NULL,
        e3 INT NOT NULL, e4 INT NOT NULL, e5 INT NOT NULL, e6 INT NOT NULL,
        par0 INT NOT NULL, par1 INT NOT NULL, par2 INT NOT NULL,
        par3 INT NOT NULL, par4 INT NOT NULL, par5 INT NOT NULL, par6 INT NOT NULL
    );
    INSERT INTO #combo_effects
    SELECT m.id, s.n,
           -- popcount
           BITAND(s.n,1) + BITAND(s.n/2,1) + BITAND(s.n/4,1) + BITAND(s.n/8,1)
           + BITAND(s.n/16,1) + BITAND(s.n/32,1) + BITAND(s.n/64,1) + BITAND(s.n/128,1)
           + BITAND(s.n/256,1) + BITAND(s.n/512,1) + BITAND(s.n/1024,1) + BITAND(s.n/2048,1)
           + BITAND(s.n/4096,1),
           -- effects per position: count pressed buttons including that position
           COALESCE(SUM(CASE WHEN BITAND(b.toggle_mask, CAST(1 AS BIGINT)) != 0
                             AND BITAND(s.n, LEFT_SHIFT(1, b.button_idx)) != 0 THEN 1 ELSE 0 END), 0),
           COALESCE(SUM(CASE WHEN BITAND(b.toggle_mask, CAST(2 AS BIGINT)) != 0
                             AND BITAND(s.n, LEFT_SHIFT(1, b.button_idx)) != 0 THEN 1 ELSE 0 END), 0),
           COALESCE(SUM(CASE WHEN BITAND(b.toggle_mask, CAST(4 AS BIGINT)) != 0
                             AND BITAND(s.n, LEFT_SHIFT(1, b.button_idx)) != 0 THEN 1 ELSE 0 END), 0),
           COALESCE(SUM(CASE WHEN BITAND(b.toggle_mask, CAST(8 AS BIGINT)) != 0
                             AND BITAND(s.n, LEFT_SHIFT(1, b.button_idx)) != 0 THEN 1 ELSE 0 END), 0),
           COALESCE(SUM(CASE WHEN BITAND(b.toggle_mask, CAST(16 AS BIGINT)) != 0
                             AND BITAND(s.n, LEFT_SHIFT(1, b.button_idx)) != 0 THEN 1 ELSE 0 END), 0),
           COALESCE(SUM(CASE WHEN BITAND(b.toggle_mask, CAST(32 AS BIGINT)) != 0
                             AND BITAND(s.n, LEFT_SHIFT(1, b.button_idx)) != 0 THEN 1 ELSE 0 END), 0),
           COALESCE(SUM(CASE WHEN BITAND(b.toggle_mask, CAST(64 AS BIGINT)) != 0
                             AND BITAND(s.n, LEFT_SHIFT(1, b.button_idx)) != 0 THEN 1 ELSE 0 END), 0),
           -- parities
           PMOD(COALESCE(SUM(CASE WHEN BITAND(b.toggle_mask, CAST(1 AS BIGINT)) != 0
                             AND BITAND(s.n, LEFT_SHIFT(1, b.button_idx)) != 0 THEN 1 ELSE 0 END), 0), 2),
           PMOD(COALESCE(SUM(CASE WHEN BITAND(b.toggle_mask, CAST(2 AS BIGINT)) != 0
                             AND BITAND(s.n, LEFT_SHIFT(1, b.button_idx)) != 0 THEN 1 ELSE 0 END), 0), 2),
           PMOD(COALESCE(SUM(CASE WHEN BITAND(b.toggle_mask, CAST(4 AS BIGINT)) != 0
                             AND BITAND(s.n, LEFT_SHIFT(1, b.button_idx)) != 0 THEN 1 ELSE 0 END), 0), 2),
           PMOD(COALESCE(SUM(CASE WHEN BITAND(b.toggle_mask, CAST(8 AS BIGINT)) != 0
                             AND BITAND(s.n, LEFT_SHIFT(1, b.button_idx)) != 0 THEN 1 ELSE 0 END), 0), 2),
           PMOD(COALESCE(SUM(CASE WHEN BITAND(b.toggle_mask, CAST(16 AS BIGINT)) != 0
                             AND BITAND(s.n, LEFT_SHIFT(1, b.button_idx)) != 0 THEN 1 ELSE 0 END), 0), 2),
           PMOD(COALESCE(SUM(CASE WHEN BITAND(b.toggle_mask, CAST(32 AS BIGINT)) != 0
                             AND BITAND(s.n, LEFT_SHIFT(1, b.button_idx)) != 0 THEN 1 ELSE 0 END), 0), 2),
           PMOD(COALESCE(SUM(CASE WHEN BITAND(b.toggle_mask, CAST(64 AS BIGINT)) != 0
                             AND BITAND(s.n, LEFT_SHIFT(1, b.button_idx)) != 0 THEN 1 ELSE 0 END), 0), 2)
    FROM #raw m
    CROSS JOIN #subs s
    LEFT JOIN #buttons b ON b.machine_id = m.id
    WHERE s.n < LEFT_SHIFT(1, m.num_buttons)
    GROUP BY m.id, s.n;

    -- ====== Recursive halving solver ======
    -- State: (mid, g0..g6, cost) — goal vector + accumulated cost
    CREATE TABLE #state (mid INT NOT NULL,
                         g0 INT NOT NULL, g1 INT NOT NULL, g2 INT NOT NULL,
                         g3 INT NOT NULL, g4 INT NOT NULL, g5 INT NOT NULL,
                         g6 INT NOT NULL, cost BIGINT NOT NULL);
    INSERT INTO #state
    SELECT mid, t0, t1, t2, t3, t4, t5, t6, CAST(0 AS BIGINT) FROM #targets;

    CREATE TABLE #next (mid INT NOT NULL,
                        g0 INT NOT NULL, g1 INT NOT NULL, g2 INT NOT NULL,
                        g3 INT NOT NULL, g4 INT NOT NULL, g5 INT NOT NULL,
                        g6 INT NOT NULL, cost BIGINT NOT NULL);

    DECLARE @depth INT = 0;
    DECLARE @mult BIGINT = 1;
    DECLARE @all_zero INT;

    SET @all_zero = (SELECT CASE WHEN COUNT(*) = (SELECT COUNT(*) FROM #state)
                            THEN 1 ELSE 0 END
                     FROM #state
                     WHERE g0 = 0 AND g1 = 0 AND g2 = 0 AND g3 = 0
                       AND g4 = 0 AND g5 = 0 AND g6 = 0);

    WHILE (@all_zero = 0 AND @depth < 40) MAX ITERATIONS 40 DO
        TRUNCATE TABLE #next;

        -- For already-zero goals, carry forward
        INSERT INTO #next
        SELECT mid, 0, 0, 0, 0, 0, 0, 0, cost
        FROM #state
        WHERE g0 = 0 AND g1 = 0 AND g2 = 0 AND g3 = 0
          AND g4 = 0 AND g5 = 0 AND g6 = 0;

        -- For non-zero goals, try all combos with matching parity
        INSERT INTO #next
        SELECT s.mid,
               (s.g0 - c.e0) / 2, (s.g1 - c.e1) / 2, (s.g2 - c.e2) / 2,
               (s.g3 - c.e3) / 2, (s.g4 - c.e4) / 2, (s.g5 - c.e5) / 2,
               (s.g6 - c.e6) / 2,
               s.cost + CAST(c.cost AS BIGINT) * @mult
        FROM #state s
        JOIN #combo_effects c ON c.mid = s.mid
             AND c.par0 = PMOD(s.g0, 2) AND c.par1 = PMOD(s.g1, 2)
             AND c.par2 = PMOD(s.g2, 2) AND c.par3 = PMOD(s.g3, 2)
             AND c.par4 = PMOD(s.g4, 2) AND c.par5 = PMOD(s.g5, 2)
             AND c.par6 = PMOD(s.g6, 2)
        WHERE NOT (s.g0 = 0 AND s.g1 = 0 AND s.g2 = 0 AND s.g3 = 0
                   AND s.g4 = 0 AND s.g5 = 0 AND s.g6 = 0)
          AND c.e0 <= s.g0 AND c.e1 <= s.g1 AND c.e2 <= s.g2
          AND c.e3 <= s.g3 AND c.e4 <= s.g4 AND c.e5 <= s.g5
          AND c.e6 <= s.g6;

        -- Keep only minimum cost per (mid, goal)
        TRUNCATE TABLE #state;
        INSERT INTO #state
        SELECT mid, g0, g1, g2, g3, g4, g5, g6, MIN(cost)
        FROM #next
        GROUP BY mid, g0, g1, g2, g3, g4, g5, g6;

        SET @depth = @depth + 1;
        SET @mult = @mult * 2;

        SET @all_zero = (SELECT CASE WHEN COUNT(*) = (SELECT COUNT(*) FROM #state)
                                THEN 1 ELSE 0 END
                         FROM #state
                         WHERE g0 = 0 AND g1 = 0 AND g2 = 0 AND g3 = 0
                           AND g4 = 0 AND g5 = 0 AND g6 = 0);
    END WHILE;

    RETURN SELECT SUM(cost) AS answer
    FROM #state
    WHERE g0 = 0 AND g1 = 0 AND g2 = 0 AND g3 = 0
      AND g4 = 0 AND g5 = 0 AND g6 = 0;

END DATAFLOW;
