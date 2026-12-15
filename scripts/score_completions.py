"""Compare two UTF-8 prefix traces. See extras/context/README.md for format."""
import argparse
from pathlib import Path


def read(path):
    rows = {}
    for line in path.read_text(encoding="utf-8-sig").splitlines():
        if line.startswith("ms "):
            continue
        case, *fields = line.split("\t")
        if case.endswith(" SKIP"):
            raise ValueError(f"Unresolved setup: {case}")
        _, _, keys, _ = case.split()
        if len(keys) != len(fields):
            raise ValueError(f"Missing prefix menu for {case}")
        rows.setdefault(case, [col.split("|") if col else [] for col in fields])
    return rows


def cost(menus, target, page_size):
    # Prefix length, one confirmation, and a key for each page advance.
    return min((length + 1 + menu.index(target) // page_size
                for length, menu in enumerate(menus, 1) if target in menu),
               default=None)


def compare(before, after, page_size):
    if before.keys() != after.keys() or not before or page_size <= 0:
        raise ValueError("Need matching nonempty traces and positive page size")
    matched = newly_found = lost = missed = improved = worse = 0
    original = current = changes = prefixes = 0
    for case, old in before.items():
        new = after[case]
        prefixes += len(old)
        changes += sum(a[:1] != b[:1] for a, b in zip(old, new))
        word = case.split()[-1]
        a, b = cost(old, word, page_size), cost(new, word, page_size)
        if a is None and b is None:
            missed += 1
        elif a is None:
            newly_found += 1
        elif b is None:
            lost += 1
        else:
            matched += 1
            original += a
            current += b
            improved += b < a
            worse += b > a
    print(f"{matched} comparable, {newly_found} newly reachable, {lost} lost, {missed} absent")
    print(f"{improved} shorter, {worse} longer, {matched-improved-worse} unchanged")
    print(f"{changes} changed first candidates across {prefixes} prefixes")
    if original:
        print(f"{original} -> {current} keys ({1-current/original:.1%} saved)")
    return int(bool(lost or changes or not matched))


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("before", type=Path)
    parser.add_argument("after", type=Path)
    parser.add_argument("--page-size", type=int, default=8)
    args = parser.parse_args()
    raise SystemExit(compare(read(args.before), read(args.after), args.page_size))
