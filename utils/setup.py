#!/usr/bin/env python3
"""Generalized AoC 2025 setup script.

Loads raw input lines into dayN.input (line_num INT, line VARCHAR).
All parsing is done in SQL.

Usage:
    python aoc2025/utils/setup.py <day> [input_file]

Examples:
    python aoc2025/utils/setup.py 7 aoc2025/day7_input.txt
    python aoc2025/utils/setup.py 7   # test data only
"""

import os
import sys

sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), ".."))
from utils import connect, create_views, execute, load_lines_table, read_input_file

# ═══════════════════════════════════════════════════════════════════
# Per-day test data
# ═══════════════════════════════════════════════════════════════════

DAY1_TEST = [
    "L68",
    "L30",
    "R48",
    "L5",
    "R60",
    "L55",
    "L1",
    "L99",
    "R14",
    "L82",
]

DAY2_TEST = (
    "11-22,95-115,998-1012,1188511880-1188511890,222220-222224,"
    "1698522-1698528,446443-446449,38593856-38593862,565653-565659,"
    "824824821-824824827,2121212118-2121212124"
)

DAY3_TEST = [
    "987654321111111",
    "811111111111119",
    "234234234234278",
    "818181911112111",
]

DAY4_TEST = [
    "..@@.@@@@.",
    "@@@.@.@.@@",
    "@@@@@.@.@@",
    "@.@@@@..@.",
    "@@.@@@@.@@",
    ".@@@@@@@.@",
    ".@.@.@.@@@",
    "@.@@@.@@@@",
    ".@@@@@@@@@",
    "@.@.@@@.@.",
]

DAY5_TEST = [
    "3-5",
    "10-14",
    "16-20",
    "12-18",
    "",
    "1",
    "5",
    "8",
    "11",
    "17",
    "32",
]

DAY6_TEST = [
    "123 328  51  64",
    " 45  64 387  23",
    "  6  98 215 314",
    "  *   +   *   +",
]

DAY7_TEST = [
    ".......S.......",
    "...............",
    ".......^.......",
    "...............",
    "......^.^......",
    "...............",
    ".....^.^.^.....",
    "...............",
    "....^.^...^....",
    "...............",
    "...^.^...^.^...",
    "...............",
    "..^...^.....^..",
    "...............",
    ".^.^.^.^.^...^.",
    "...............",
]

DAY8_TEST = [
    "162,817,812",
    "57,618,57",
    "906,360,560",
    "592,479,940",
    "352,342,300",
    "466,668,158",
    "542,29,236",
    "431,825,988",
    "739,650,466",
    "52,470,668",
    "216,146,977",
    "819,987,18",
    "117,168,530",
    "805,96,715",
    "346,949,466",
    "970,615,88",
    "941,993,340",
    "862,61,35",
    "984,92,344",
    "425,690,689",
]

DAY9_TEST = [
    "7,1",
    "11,1",
    "11,7",
    "9,7",
    "9,5",
    "2,5",
    "2,3",
    "7,3",
]

DAY10_TEST = [
    "[.##.] (3) (1,3) (2) (2,3) (0,2) (0,1) {3,5,4,7}",
    "[...#.] (0,2,3,4) (2,3) (0,4) (0,1,2) (1,2,3,4) {7,5,12,7,2}",
    "[.###.#] (0,1,2,3,4) (0,3,4) (0,1,2,4,5) (1,2) {10,11,11,5,10,5}",
]

DAY11_TEST = [
    "aaa: you hhh",
    "you: bbb ccc",
    "bbb: ddd eee",
    "ccc: ddd eee fff",
    "ddd: ggg",
    "eee: out",
    "fff: out",
    "ggg: out",
    "hhh: ccc fff iii",
    "iii: out",
]

DAY12_TEST = [
    "0:",
    "###",
    "##.",
    "##.",
    "",
    "1:",
    "###",
    "##.",
    ".##",
    "",
    "2:",
    ".##",
    "###",
    "##.",
    "",
    "3:",
    "##.",
    "###",
    "##.",
    "",
    "4:",
    "###",
    "#..",
    "###",
    "",
    "5:",
    "###",
    ".#.",
    "###",
    "",
    "4x4: 0 0 0 0 2 0",
    "12x5: 1 0 1 0 2 2",
    "12x5: 1 0 1 0 3 2",
]


# ═══════════════════════════════════════════════════════════════════
# Generic setup: all days use (line_num INT, line VARCHAR)
# ═══════════════════════════════════════════════════════════════════

TEST_DATA = {
    1: DAY1_TEST,
    2: [DAY2_TEST],  # single line
    3: DAY3_TEST,
    4: DAY4_TEST,
    5: DAY5_TEST,
    6: DAY6_TEST,
    7: DAY7_TEST,
    8: DAY8_TEST,
    9: DAY9_TEST,
    10: DAY10_TEST,
    11: DAY11_TEST,
    12: DAY12_TEST,
}


def main():
    if len(sys.argv) < 2:
        print(f"Usage: {sys.argv[0]} <day> [input_file]")
        sys.exit(1)

    day = int(sys.argv[1])
    input_file = sys.argv[2] if len(sys.argv) > 2 else None

    if day not in TEST_DATA:
        print(f"Unknown day: {day}")
        sys.exit(1)

    schema = f"day{day}"
    conn = connect()
    cursor = conn.cursor()

    print(f"Creating schema {schema}...")
    execute(cursor, f"CREATE SCHEMA IF NOT EXISTS {schema}")

    print("Loading test data...")
    load_lines_table(cursor, f"{schema}.input_test", TEST_DATA[day])

    if input_file:
        print(f"Loading real input from {input_file}...")
        lines = read_input_file(input_file)
        load_lines_table(cursor, f"{schema}.input_real", lines)

    print("Creating views...")
    create_views(cursor, schema, ["input"])

    cursor.close()
    conn.close()
    print("Done.")


if __name__ == "__main__":
    main()
