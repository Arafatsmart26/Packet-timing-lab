"""Summarize routed Vivado 2024.2 reports. Run from the repository root."""
import csv
import re
from pathlib import Path


def field(report, pattern):
    match = re.search(pattern, report)
    if not match:
        raise ValueError(f"Missing report field: {pattern}")
    return match.group(1)


def collect(variant):
    directory = Path("build", variant)

    def read(name):
        return (directory / (name + ".rpt")).read_text(encoding="utf-8", errors="replace")

    setup = read("internal_max")
    hold = read("internal_min")
    util = read("utilization")
    timing = read("timing")
    slack = r"Slack\s*\(\w+\)\s*:\s*([-\d.]+)ns"
    return {
        "variant": variant,
        "cycles": {"flat": 1, "pipe": 3, "tree": 6}[variant],
        "internal_setup_ns": field(setup, slack),
        "internal_hold_ns": field(hold, slack),
        "all_setup_ns": field(timing, r"Setup\s*:.*?Worst Slack\s+([-\d.]+)ns"),
        "all_hold_ns": field(timing, r"Hold\s*:.*?Worst Slack\s+([-\d.]+)ns"),
        "start": field(setup, r"Source:\s+(\S+)"),
        "end": field(setup, r"Destination:\s+(\S+)"),
        "levels": field(setup, r"Logic Levels:\s+(\d+)"),
        "logic_ns": field(setup, r"\(logic ([\d.]+)ns"),
        "route_ns": field(setup, r"route ([\d.]+)ns"),
        "luts": field(util, r"Slice LUTs\s*\|\s*(\d+)"),
        "registers": field(util, r"Slice Registers\s*\|\s*(\d+)"),
        "estimated_dynamic_W": field(read("power"), r"Dynamic \(W\)\s*\|\s*([\d.]+)"),
        "routing_errors": field(read("route"), r"nets with routing errors.*?:\s*(\d+)"),
    }


if __name__ == "__main__":
    rows = [collect(name) for name in ("flat", "pipe", "tree")]
    Path("results").mkdir(exist_ok=True)
    with Path("results/comparison.csv").open("w", newline="", encoding="utf-8") as out:
        writer = csv.DictWriter(out, fieldnames=rows[0], lineterminator="\n")
        writer.writeheader()
        writer.writerows(rows)
    for row in rows:
        print(row)
