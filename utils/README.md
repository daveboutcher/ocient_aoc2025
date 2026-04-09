# AoC 2025 Utilities

Helper scripts for loading puzzle input and running SQL solutions against an
Ocient database.

## Prerequisites

- Python 3.10+
- `pyocient` driver (`pip install pyocient`)
- Access to an Ocient database instance

Connection details are configured in `__init__.py` via the `DSN` variable.

## Scripts

### `setup.py` — Load Input Data

Loads raw input lines into `dayN.input_test` and `dayN.input_real` tables,
then creates a `dayN.input` view pointing at the test data by default.

```bash
# Load test data only (embedded in the script)
python utils/setup.py 7

# Load test data + real puzzle input from a file
python utils/setup.py 7 day7_input.txt
```

Every day uses the same table schema:

```sql
CREATE TABLE dayN.input (line_num INT NOT NULL, line VARCHAR NOT NULL)
```

Test data for each day is embedded directly in `setup.py`. Real puzzle input
files are not included in the repository (per Advent of Code rules).

### `run.py` — Execute SQL Solutions

Runs a SQL file against the database and prints results. Use `--use` to switch
the input view between test and real data before execution.

```bash
# Run with whatever the view currently points at
python run.py day1_part1.sql

# Switch to test data, then run
python run.py day1_part1.sql --use test

# Switch to real data, then run
python run.py day1_part1.sql --use real
```

## Shared Utilities (`__init__.py`)

The package exports:

- **`connect()`** — Return a `pyocient` connection to the AoC database
- **`execute(cursor, sql)`** — Execute SQL with truncated logging
- **`read_input_file(path)`** — Read a puzzle input file, strip trailing blanks
- **`load_lines_table(cursor, table, lines)`** — Drop/create/bulk-insert a
  `(line_num, line)` table
- **`create_views(cursor, schema, table_names)`** — Create views pointing at
  `_test` or `_real` tables
