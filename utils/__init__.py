"""Shared AoC 2025 database utilities."""

import pyocient

DSN = "ocient://dave:dave@ur-sql0.corp.ocient.com/aoc2025"


def connect():
    """Return a pyocient connection to the AoC database."""
    return pyocient.connect(DSN)


def execute(cursor, sql):
    """Execute SQL with truncated logging."""
    print(f"  {sql[:80]}...")
    cursor.execute(sql)


def read_input_file(path):
    """Read an input file, strip trailing blank lines, preserve content."""
    with open(path) as f:
        lines = [line.rstrip("\n") for line in f]
    while lines and lines[-1].strip() == "":
        lines.pop()
    return lines


def load_lines_table(cursor, table, lines, id_col="line_num", val_col="line",
                     val_type="VARCHAR NOT NULL"):
    """Drop/create a (id, value) table and bulk-insert lines."""
    execute(cursor, f"DROP TABLE IF EXISTS {table}")
    execute(cursor, f"CREATE TABLE {table} ({id_col} INT NOT NULL, {val_col} {val_type})")
    if not lines:
        return
    for start in range(0, len(lines), 500):
        batch = lines[start:start + 500]
        vals = ", ".join(
            f"({start + i + 1}, '{line}')" for i, line in enumerate(batch)
        )
        execute(cursor, f"INSERT INTO {table} VALUES {vals}")
    print(f"  Loaded {len(lines)} rows into {table}")


def create_views(cursor, schema, table_names, suffix="test"):
    """Create views pointing to _test or _real tables."""
    for tbl in table_names:
        execute(cursor, f"CREATE OR REPLACE VIEW {schema}.{tbl} AS SELECT * FROM {schema}.{tbl}_{suffix}")
