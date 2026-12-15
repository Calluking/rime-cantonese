"""Raise word-frequency floors without importing Mandarin pronunciation or spelling."""
import argparse
from collections import defaultdict
from hashlib import sha256
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]


def checked(path, digest):
    data = path.read_bytes()
    if sha256(data).hexdigest() != digest:
        raise ValueError(f"Unexpected input: {path}")
    return data.decode("utf-8").splitlines()


def build(essay, jieba, mapping):
    simplified = {}
    for line in checked(mapping, "9ff46a7d30e5765375eb13d33f2b03a34d298913caf2b120380679f33ae1642d"):
        if not line.startswith("#") and "\t" in line:
            key, values = line.split("\t")
            if len(key) == 1:
                simplified[ord(key)] = values.split()[0]

    freq = {}
    for line in checked(jieba, "7197c3211ddd98962b036cdf40324d1ea2bfaa12bd028e68faa70111a88e12a8"):
        word, count, _ = line.split()
        freq[word] = int(count)

    weights = {}
    for line in essay.read_text(encoding="utf-8").splitlines():
        word, value = line.split("\t")
        weights[word] = max(weights.get(word, 0), int(value))

    forms = defaultdict(set)
    words = (ROOT / "jyut6ping3.words.dict.yaml").read_text(encoding="utf-8")
    for row in words.split("\n...\n", 1)[1].splitlines():
        word = row.split("\t")[0]
        if 2 <= len(word) <= 4:
            forms[word.translate(simplified)].add(word)

    # Only score unambiguous forms with an existing Jyutping entry.
    # Dampen the long tail and cap influence below common conversational words.
    for key, variants in forms.items():
        count = freq.get(key, 0)
        if count >= 100 and len(variants) == 1:
            word, = variants
            weights[word] = max(weights.get(word, 0), min(1200, count * 2))

    # Editorial tiers for Cantonese speech and contemporary computer terms.
    for row in (ROOT / "scripts/rank_floors.txt").read_text(encoding="utf-8").splitlines():
        if not row or row.startswith("#"):
            continue
        floor, *terms = row.split()
        for word in terms:
            weights[word] = max(weights.get(word, 0), int(floor))
    # Keep the informal spelling selectable without biasing sentence composition.
    if "我地" in weights:
        weights["我地"] = min(weights["我地"], 300)
    return weights


if __name__ == "__main__":
    cli = argparse.ArgumentParser(description=__doc__)
    cli.add_argument("essay", type=Path)
    cli.add_argument("jieba", type=Path)
    cli.add_argument("mapping", type=Path)
    cli.add_argument("output", type=Path)
    args = cli.parse_args()
    weights = build(args.essay, args.jieba, args.mapping)
    with args.output.open("x", encoding="utf-8", newline="\n") as out:
        for word, weight in weights.items():
            print(word, weight, sep="\t", file=out)
