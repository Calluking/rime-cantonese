"""Check candidate positions from a trace_completions.ps1 -Sentences default run."""
from pathlib import Path
import sys


def check(path):
    fixture = Path(__file__).resolve().parents[1] / "extras/context/rank-regressions.txt"
    cases = fixture.read_text(encoding="utf8").splitlines()
    rows = [row for row in path.read_text(encoding="utf-8-sig").splitlines()
            if not row.startswith(("setup ", "ms "))]
    for case, row in zip(cases, rows, strict=True):
        rank, target, code = case.split()
        label, expected, menu = row.split(" ", 2)
        index = {"first": 0, "second": 1}[rank]
        if (label, expected) != (rank, target) or menu.split("|")[index:index+1] != [target]:
            raise ValueError(f"{code} expected {rank} {target}, saw {row}")
    print(len(rows), "candidate ranks verified")


if __name__ == "__main__":
    check(Path(sys.argv[1]))
