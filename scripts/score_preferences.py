"""Check the synthetic preference replay and report paired first-choice changes."""
import argparse
from pathlib import Path


def read(path):
    rounds = {}
    for line in path.read_text(encoding="utf-8-sig").splitlines():
        if line.startswith(("ms ", "commit ")):
            continue
        number, prior, code, target, rank, first = line.split()
        key = prior, code, target
        rows = rounds.setdefault(int(number), {})
        if key in rows or int(rank) < 1 or (rank == "1") != (first == target):
            raise ValueError(f"Invalid result in {path}: {line}")
        rows[key] = first, int(rank)
    if set(rounds) != set(range(5)) or any(len(rows) != 12 for rows in rounds.values()):
        raise ValueError(f"Expected five rounds of 12 cases in {path}")
    return rounds


def compare(before, after):
    for number in range(5):
        old, new = before[number], after[number]
        if old.keys() != new.keys() or old.keys() != before[0].keys():
            raise ValueError("Different cases or preference directions")
        a = {key for key, (_, rank) in old.items() if rank == 1}
        b = {key for key, (_, rank) in new.items() if rank == 1}
        print(f"{number} confirmations: {len(a)} -> {len(b)} first, "
              f"{len(b-a)} gains, {len(a-b)} losses")
        if number < 2 and old != new:
            raise ValueError("Ranking changed before two confirmations")
        if number >= 2 and len(b) != 12:
            raise ValueError("Missed a repeated preference")


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("off", type=Path)
    parser.add_argument("on", type=Path)
    args = parser.parse_args()
    compare(read(args.off), read(args.on))
