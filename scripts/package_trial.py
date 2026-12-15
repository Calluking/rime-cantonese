"""Assemble only known files from the checkout. Never read a live profile."""
from hashlib import sha256
from pathlib import Path
import sys
from zipfile import ZipFile, ZipInfo, ZIP_DEFLATED

ROOT = Path(__file__).resolve().parents[1]


def source(name):
    return (ROOT / name).read_bytes().replace(b"\r\n", b"\n")


def files():
    for name in ("LICENSE-CC-BY", "LICENSE-ODbL", "LICENSE-jieba", "README-en.md",
                 "extras/ranking.md", "extras/ranking-cases.txt", "extras/context/README.md",
                 "extras/context/completion-cases.txt", "extras/context/multi-examples.txt",
                 "extras/context/messages.txt", "extras/context/messages-extra.txt",
                 "extras/context/preferences.txt", "extras/context/preferences-control.txt",
                 "extras/sentences/README.md", "extras/sentences/INSTALL.md",
                 "extras/sentences/replay.txt", "extras/sentences/holdout.txt",
                 "extras/context/reset-personal.ps1", "extras/sentences/credits.tsv",
                 "extras/sentences/SOURCES.md", "extras/sentences/vocabulary.txt"):
        yield name, source(name)
    yield "INSTALL.md", source("extras/sentences/INSTALL.md")
    for name in ("jyut6ping3.schema.yaml", "jyut6ping3_ipa.schema.yaml",
                 "symbols_cantonese.yaml", "essay-cantonese.txt",
                 "opencc/HKVariantsFull.txt", "opencc/t2hkf.json"):
        yield "profile/" + name, source(name)
    for table in ("", ".chars", ".words", ".phrase", ".lettered", ".maps"):
        name = "jyut6ping3" + table + ".dict.yaml"
        yield "profile/" + name, source(name)
    for module in ("completions", "context", "initials", "model", "next",
                   "pairs", "personal", "sentence", "shortcuts", "stroke"):
        name = "lua/cantonese_" + module + ".lua"
        folder = "stroke" if module == "stroke" else "context"
        yield "profile/" + name, source(f"extras/{folder}/{name}")
    patch = source("extras/context/jyut6ping3.custom.yaml")
    stroke = source("extras/stroke/jyut6ping3.custom.yaml").split(b"\n", 1)[1]
    patch = patch.replace(b"patch:\n", b"patch:\n" + stroke.replace(b"@before 0", b"@before 1"))
    yield "profile/jyut6ping3.custom.yaml", patch


def package(target):
    items = dict(files())
    manifest = "".join(f"{sha256(data).hexdigest()}  {name}\n"
                       for name, data in sorted(items.items()))
    items["MANIFEST.sha256"] = manifest.encode()
    with ZipFile(target, "w") as out:
        for name, data in sorted(items.items()):
            out.writestr(ZipInfo(name), data, compress_type=ZIP_DEFLATED)
    digest = sha256(target.read_bytes()).hexdigest()
    target.with_suffix(".zip.sha256").write_bytes(f"{digest}  {target.name}\n".encode())
    print(digest, target.stat().st_size)


if __name__ == "__main__":
    package(Path(sys.argv[1]))
