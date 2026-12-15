"""Check imported rows once and enforce local input regressions."""
from collections import Counter
import re
import sys
import yaml
from review_tables import ROOT, rows

# Loanword spellings already used in the mixed-language table.
LOANS = {"vi1", "iks1", "feel", "es1", "plen1", "i1", "i6", "in1", "it1"}
SYLLABLE = re.compile(r"(gw?|kw?|ng?|sh?|[bpmfdtlhzcjw])?(aa?|eo?|oe?|[iu]|yu|ng|m)([iumptk]|ng?)?([1-6])")
REQUIRED = {
    ("9up", "gau1 ap1"),
    ("Hap唔Happy", "hep1 m4 hep1 pi2"),
    ("Hap唔Happy呀", "hep1 m4 hep1 pi2 aa3"),
    ("common-sense", "kam1 man1 sen1 si2"),
    ("試下", "si3 haa5"), ("坐下", "co5 haa5"), ("坐下", "co5 haa6"),
    ("整下", "zing2 haa5"), ("跳下", "tiu3 haa5"), ("做下", "zou6 haa5"),
}
OBSOLETE = {("Hap唔Happy呀", "hep1 m4 hep1 pi2"), ("common-sense", "kam1 man1")}


def valid(code):
    match = SYLLABLE.fullmatch(code)
    if not match:
        return False
    initial, vowel, final, _ = match.groups()
    if vowel == "eo":
        return final in ("t", "i", "n")
    if vowel in ("i", "yu") and not initial:
        return code in ("ik1", "ik6")
    if vowel == "u" and not initial:
        return final in ("ng", "k")
    if vowel in ("m", "ng"):
        return initial in (None, "h") and not final
    return True


def check():
    header = (ROOT / "jyut6ping3.dict.yaml").read_text(encoding="utf-8").split("\n...\n")[0]
    tables = yaml.safe_load(header)["import_tables"]
    if len(set(tables)) != len(tables):
        yield "Duplicate import"
    found = set()
    for name in ["jyut6ping3", *tables]:
        counts = Counter()
        uncoded = name in ("jyut6ping3.maps", "jyut6ping3.phrase")
        for row in rows(name):
            word, code = (row + [""])[:2]
            pair = (word, code)
            counts[pair] += 1
            if not word.strip() or len(row) > 3 or (not code.strip() and not uncoded):
                yield f"{name}: malformed {row}"
            if pair in REQUIRED:
                found.add(pair)
            if pair in OBSOLETE:
                yield f"{name}: obsolete {pair}"
            # Upstream validates the phonology of generated char and word data.
            if name not in ("jyut6ping3.chars", "jyut6ping3.words"):
                for syllable in code.split():
                    if name == "jyut6ping3.lettered" and syllable in LOANS:
                        continue
                    if not valid(syllable):
                        yield f"{name}: invalid syllable {syllable} in {word}"
        if not counts:
            yield f"{name}: empty table"
        print(name, sum(counts.values()), "entries")
        for (word, code), count in counts.items():
            # Existing uncoded duplicates in the large legacy phrase list.
            limit = 2 if name == "jyut6ping3.phrase" and word in ("叻晒", "夠晒") else 1
            if count > limit:
                yield f"{name}: {count} copies of {word} {code}"
    for pair in sorted(REQUIRED - found):
        yield f"Missing {pair}"


if __name__ == "__main__":
    errors = list(check())
    for error in errors:
        print(error, file=sys.stderr)
    sys.exit(bool(errors))
