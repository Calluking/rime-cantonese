"""Export local entries for editorial review before moving anything upstream."""
import argparse
import csv
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]


def rows(name):
    path = ROOT / (name + ".dict.yaml")
    with path.open(encoding="utf-8") as stream:
        for line in stream:
            if line.strip() == "...":
                break
        else:
            raise ValueError(f"{path}: missing header terminator")
        for line in stream:
            text = line.rstrip("\r\n")
            if text.strip() and not text.startswith("#"):
                yield text.split("\t")


def export(output):
    upstream = {}
    for name in ("jyut6ping3.chars", "jyut6ping3.words"):
        for word, code, *_ in rows(name):
            upstream.setdefault(word, set()).add(code)
    with output.open("x", encoding="utf-8", newline="") as stream:
        writer = csv.writer(stream)
        writer.writerow(["char", "jyutping", "source", "review", "existing_readings"])
        for table in ("lettered", "maps", "phrase"):
            seen = set()
            for row in rows("jyut6ping3." + table):
                word, code = (row + [""])[:2]
                if (word, code) in seen:
                    continue
                seen.add((word, code))
                existing = upstream.get(word, set())
                if code and code in existing:
                    status = "already present"
                elif not code:
                    status = "verify reading"
                elif existing:
                    status = "compare readings"
                else:
                    status = "review new entry"
                writer.writerow([word, code, table, status, " | ".join(sorted(existing))])


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("output", type=Path)
    export(parser.parse_args().output)
