#!/usr/bin/env python3
"""Execute a SQL file (typically a dataflow) via pyocient and print results.

Dataflows read from a <dayN>.input view. Use --use to switch the view target
before running:

  run.py day1_part1.sql                  # uses current view target
  run.py day1_part1.sql --use test       # points day1.input -> day1.input_test
  run.py day1_part1.sql --use real       # points day1.input -> day1.input_real
"""

import re
import sys

import pyocient

DSN = "ocient://dave:dave@ur-sql0.corp.ocient.com/aoc2025"


def main():
    if len(sys.argv) < 2:
        print(f"Usage: {sys.argv[0]} <sql_file> [--use test|real]")
        sys.exit(1)

    sql_file = sys.argv[1]

    with open(sql_file) as f:
        sql = f.read()

    conn = pyocient.connect(DSN)
    cursor = conn.cursor()

    # Switch views if --use is specified
    if "--use" in sys.argv:
        idx = sys.argv.index("--use")
        target = sys.argv[idx + 1]  # "test" or "real"
        match = re.search(r"(day\d+)", sql_file)
        if match:
            schema = match.group(1)
            # Find all dayN.viewname references in the SQL
            view_names = set(re.findall(rf"{schema}\.(\w+)", sql))
            for vname in sorted(view_names):
                try:
                    view_sql = f"CREATE OR REPLACE VIEW {schema}.{vname} AS SELECT * FROM {schema}.{vname}_{target}"
                    print(f"Switching {schema}.{vname} -> {schema}.{vname}_{target}")
                    cursor.execute(view_sql)
                except Exception:
                    pass

    print(f"Running {sql_file}...")
    cursor = conn.cursor()
    cursor.execute(sql)

    try:
        rows = cursor.fetchall()
        for row in rows:
            print(row)
    except pyocient.Error:
        pass

    cursor.close()
    conn.close()


if __name__ == "__main__":
    main()
