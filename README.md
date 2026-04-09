# Advent of Code 2025 — Solved in Ocient SQL

All 12 days of [Everybody Codes 2025](https://everybody.codes/) (the Advent of Code
companion event), both parts, solved entirely in SQL on the
[Ocient](https://ocient.com/) hyperscale database.

## Constraint

Every puzzle reads from a single generic input table:

```sql
CREATE TABLE dayN.input (line_num INT NOT NULL, line VARCHAR NOT NULL)
```

Raw text in, answers out. All parsing—splitting strings, computing bitmasks
from ASCII art, extracting graph edges—happens in SQL. No preprocessing.

## Structure

```
aoc2025/
├── day1_part1.sql      # Day 1 Part 1 solution
├── day1_part2.sql      # Day 1 Part 2 solution
├── ...                 # Days 2-12, same pattern
├── run.py              # Execute a SQL file and print results
└── utils/
    ├── __init__.py     # Shared database utilities
    └── setup.py        # Load test/real input data
```

## SQL Patterns Used

- **CTEs** for single-pass solutions: parse input in the first CTE, solve in the rest
- **Dataflows** (`BEGIN QUERY DATAFLOW ... END DATAFLOW`) for iterative problems:
  loops, mutable temp tables, convergence checks
- **Window functions**: running sums, island grouping, prefix max
- **Bit manipulation**: `BITXOR`, `BITAND`, `LEFT_SHIFT` for bitmask problems
- **String functions**: `SPLIT_PART`, `SUBSTRING`, `POSITION`, `REPLACE` for
  parsing structured text from raw input lines

## Highlights

| Day | Technique | Notes |
|-----|-----------|-------|
| 1   | Window `SUM() OVER` + `PMOD` | Running dial position in one pass |
| 2   | Closed-form arithmetic | Sum-of-consecutive-integers, zero iteration |
| 4   | Dataflow cellular automaton | Hash-join neighbor counting, iterate to convergence |
| 6   | Island grouping + `STRING_AGG` | Transpose a grid, `DENSE_RANK` over gap pattern |
| 10  | Dataflow recursive halving | 220-line solver with bitmask parsing and parity pruning |
| 11  | Dataflow backward DP | DAG path counting with iterative layer resolution |

## Running

See [utils/README.md](utils/README.md) for setup and execution instructions.
