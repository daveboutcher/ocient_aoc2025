-- Advent of Code 2025 - Day 10, Part 1
-- Toggle machines: find minimum button presses per machine, sum all.
-- Each button pressed 0 or 1 times (XOR cancellation). Enumerate all
-- 2^m subsets per machine (m <= 13), compute XOR, match target.
BEGIN QUERY DATAFLOW
    -- ====== Parse machines and buttons from raw input ======
    -- Positions 0..20 for bit computation
    CREATE TABLE #pos (p INT NOT NULL);
    INSERT INTO #pos VALUES (0),(1),(2),(3),(4),(5),(6),(7),(8),(9),
                             (10),(11),(12),(13),(14),(15),(16),(17),(18),(19),(20);

    -- Button occurrence indices 1..13
    CREATE TABLE #bidx (bi INT NOT NULL);
    INSERT INTO #bidx VALUES (1),(2),(3),(4),(5),(6),(7),(8),(9),(10),(11),(12),(13);

    -- Comma-separated index positions within a button group 1..20
    CREATE TABLE #ipos (ip INT NOT NULL);
    INSERT INTO #ipos VALUES (1),(2),(3),(4),(5),(6),(7),(8),(9),(10),
                              (11),(12),(13),(14),(15),(16),(17),(18),(19),(20);

    -- Extract key fields from each input line
    CREATE TABLE #raw (id INT NOT NULL, target_str VARCHAR NOT NULL, num_buttons INT NOT NULL, line VARCHAR NOT NULL);
    INSERT INTO #raw
    SELECT line_num,
           SUBSTRING(line, POSITION('[', line) + 1,
                     POSITION(']', line) - POSITION('[', line) - 1),
           LENGTH(line) - LENGTH(REPLACE(line, '(', '')),
           line
    FROM day10.input;

    -- Machines: compute target_mask bitmask from target_str
    CREATE TABLE #machines (id INT NOT NULL, num_buttons INT NOT NULL, target_mask BIGINT NOT NULL);
    INSERT INTO #machines
    SELECT r.id, r.num_buttons,
           SUM(CASE WHEN SUBSTRING(r.target_str, p.p + 1, 1) = '#'
                    THEN LEFT_SHIFT(CAST(1 AS BIGINT), p.p)
                    ELSE CAST(0 AS BIGINT) END)
    FROM #raw r
    CROSS JOIN #pos p
    WHERE p.p < LENGTH(r.target_str)
    GROUP BY r.id, r.num_buttons;

    -- Buttons: extract each (indices) group, compute toggle_mask
    -- SPLIT_PART(line, '(', N+1) gives text after Nth '('; take before ')'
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

    -- ====== Original solution logic below ======
    -- Generate subset numbers 0..8191 (2^13 - 1)
    CREATE TABLE #subs (n INT NOT NULL);
    INSERT INTO #subs
    SELECT t1.v*4096 + t2.v*2048 + t3.v*1024 + t4.v*512 + t5.v*256
         + t6.v*128 + t7.v*64 + t8.v*32 + t9.v*16 + t10.v*8
         + t11.v*4 + t12.v*2 + t13.v
    FROM (SELECT 0 AS v UNION ALL SELECT 1) t1,
         (SELECT 0 AS v UNION ALL SELECT 1) t2,
         (SELECT 0 AS v UNION ALL SELECT 1) t3,
         (SELECT 0 AS v UNION ALL SELECT 1) t4,
         (SELECT 0 AS v UNION ALL SELECT 1) t5,
         (SELECT 0 AS v UNION ALL SELECT 1) t6,
         (SELECT 0 AS v UNION ALL SELECT 1) t7,
         (SELECT 0 AS v UNION ALL SELECT 1) t8,
         (SELECT 0 AS v UNION ALL SELECT 1) t9,
         (SELECT 0 AS v UNION ALL SELECT 1) t10,
         (SELECT 0 AS v UNION ALL SELECT 1) t11,
         (SELECT 0 AS v UNION ALL SELECT 1) t12,
         (SELECT 0 AS v UNION ALL SELECT 1) t13;

    -- Filter to valid subsets per machine
    CREATE TABLE #ms (mid INT NOT NULL, n INT NOT NULL);
    INSERT INTO #ms
    SELECT m.id, s.n
    FROM #machines m
    CROSS JOIN #subs s
    WHERE s.n < LEFT_SHIFT(CAST(1 AS INT), m.num_buttons);

    RETURN SELECT SUM(min_presses) AS answer
    FROM (
        SELECT ms.mid,
               MIN(
                   BITAND(ms.n,1) + BITAND(ms.n/2,1) + BITAND(ms.n/4,1) +
                   BITAND(ms.n/8,1) + BITAND(ms.n/16,1) + BITAND(ms.n/32,1) +
                   BITAND(ms.n/64,1) + BITAND(ms.n/128,1) + BITAND(ms.n/256,1) +
                   BITAND(ms.n/512,1) + BITAND(ms.n/1024,1) + BITAND(ms.n/2048,1) +
                   BITAND(ms.n/4096,1)
               ) AS min_presses
        FROM #ms ms
        JOIN #machines m ON m.id = ms.mid
        LEFT JOIN #buttons b0  ON b0.machine_id  = ms.mid AND b0.button_idx  = 0
        LEFT JOIN #buttons b1  ON b1.machine_id  = ms.mid AND b1.button_idx  = 1
        LEFT JOIN #buttons b2  ON b2.machine_id  = ms.mid AND b2.button_idx  = 2
        LEFT JOIN #buttons b3  ON b3.machine_id  = ms.mid AND b3.button_idx  = 3
        LEFT JOIN #buttons b4  ON b4.machine_id  = ms.mid AND b4.button_idx  = 4
        LEFT JOIN #buttons b5  ON b5.machine_id  = ms.mid AND b5.button_idx  = 5
        LEFT JOIN #buttons b6  ON b6.machine_id  = ms.mid AND b6.button_idx  = 6
        LEFT JOIN #buttons b7  ON b7.machine_id  = ms.mid AND b7.button_idx  = 7
        LEFT JOIN #buttons b8  ON b8.machine_id  = ms.mid AND b8.button_idx  = 8
        LEFT JOIN #buttons b9  ON b9.machine_id  = ms.mid AND b9.button_idx  = 9
        LEFT JOIN #buttons b10 ON b10.machine_id = ms.mid AND b10.button_idx = 10
        LEFT JOIN #buttons b11 ON b11.machine_id = ms.mid AND b11.button_idx = 11
        LEFT JOIN #buttons b12 ON b12.machine_id = ms.mid AND b12.button_idx = 12
        WHERE BITXOR(
            CASE WHEN BITAND(ms.n, 1)    != 0 THEN COALESCE(b0.toggle_mask,  CAST(0 AS BIGINT)) ELSE CAST(0 AS BIGINT) END,
            BITXOR(
            CASE WHEN BITAND(ms.n, 2)    != 0 THEN COALESCE(b1.toggle_mask,  CAST(0 AS BIGINT)) ELSE CAST(0 AS BIGINT) END,
            BITXOR(
            CASE WHEN BITAND(ms.n, 4)    != 0 THEN COALESCE(b2.toggle_mask,  CAST(0 AS BIGINT)) ELSE CAST(0 AS BIGINT) END,
            BITXOR(
            CASE WHEN BITAND(ms.n, 8)    != 0 THEN COALESCE(b3.toggle_mask,  CAST(0 AS BIGINT)) ELSE CAST(0 AS BIGINT) END,
            BITXOR(
            CASE WHEN BITAND(ms.n, 16)   != 0 THEN COALESCE(b4.toggle_mask,  CAST(0 AS BIGINT)) ELSE CAST(0 AS BIGINT) END,
            BITXOR(
            CASE WHEN BITAND(ms.n, 32)   != 0 THEN COALESCE(b5.toggle_mask,  CAST(0 AS BIGINT)) ELSE CAST(0 AS BIGINT) END,
            BITXOR(
            CASE WHEN BITAND(ms.n, 64)   != 0 THEN COALESCE(b6.toggle_mask,  CAST(0 AS BIGINT)) ELSE CAST(0 AS BIGINT) END,
            BITXOR(
            CASE WHEN BITAND(ms.n, 128)  != 0 THEN COALESCE(b7.toggle_mask,  CAST(0 AS BIGINT)) ELSE CAST(0 AS BIGINT) END,
            BITXOR(
            CASE WHEN BITAND(ms.n, 256)  != 0 THEN COALESCE(b8.toggle_mask,  CAST(0 AS BIGINT)) ELSE CAST(0 AS BIGINT) END,
            BITXOR(
            CASE WHEN BITAND(ms.n, 512)  != 0 THEN COALESCE(b9.toggle_mask,  CAST(0 AS BIGINT)) ELSE CAST(0 AS BIGINT) END,
            BITXOR(
            CASE WHEN BITAND(ms.n, 1024) != 0 THEN COALESCE(b10.toggle_mask, CAST(0 AS BIGINT)) ELSE CAST(0 AS BIGINT) END,
            BITXOR(
            CASE WHEN BITAND(ms.n, 2048) != 0 THEN COALESCE(b11.toggle_mask, CAST(0 AS BIGINT)) ELSE CAST(0 AS BIGINT) END,
            CASE WHEN BITAND(ms.n, 4096) != 0 THEN COALESCE(b12.toggle_mask, CAST(0 AS BIGINT)) ELSE CAST(0 AS BIGINT) END
            ))))))))))))
        = m.target_mask
        GROUP BY ms.mid
    ) t;
END DATAFLOW;
