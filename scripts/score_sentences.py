"""Score first results in Weasel sentence traces, including mixed-script text."""
from pathlib import Path
import sys


def edits(a, b):
    row = list(range(len(b) + 1))
    for i, c in enumerate(a, 1):
        new = [i]
        for j, d in enumerate(b, 1):
            new.append(min(row[j]+1, new[-1]+1, row[j-1]+(c != d)))
        row = new
    return row[-1]


def read(path):
    trace = {}
    for line in Path(path).read_text(encoding="utf-8-sig").splitlines():
        if line.startswith(("ms ", "setup ")):
            continue
        group, target, menu = line.split(" ", 2)
        key = group, target
        if key in trace or not menu:
            raise ValueError(line)
        trace[key] = menu.split("|")
    return trace


def compare(cases, before, after):
    keys = [tuple(line.split()[:2]) for line in
            Path(cases).read_text(encoding="utf8").splitlines()]
    if not keys or list(before) != keys or list(after) != keys:
        raise ValueError("Missing or reordered cases")
    for group in sorted({g for g, _ in keys}) + ["total"]:
        part = [k for k in keys if k[0] == group or group == "total"]
        print(group, len(part), "cases")
        for trace in (before, after):
            errors = sum(edits(k[1], trace[k][0]) for k in part)
            chars = sum(len(k[1]) for k in part)
            hits = sum(k[1] == trace[k][0] for k in part)
            print(f"  {hits} exact, {errors}/{chars} edits ({errors/chars:.1%} CER)")
        gains = sum(before[k][0] != k[1] == after[k][0] for k in part)
        losses = sum(before[k][0] == k[1] != after[k][0] for k in part)
        print("  gains", gains, "losses", losses,
              "changed menus", sum(before[k] != after[k] for k in part))


if __name__ == "__main__":
    compare(sys.argv[1], read(sys.argv[2]), read(sys.argv[3]))
