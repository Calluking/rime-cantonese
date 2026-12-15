"""Build an isolated Traditional Cantonese schema with no reverse-lookup packages."""
from pathlib import Path
from zipfile import ZipFile, ZIP_DEFLATED
import argparse
import yaml

ROOT = Path(__file__).resolve().parents[1]
ID = "jyut6ping3_mobile"


def build(target):
    source = yaml.safe_load((ROOT / "jyut6ping3.schema.yaml").read_text(encoding="utf-8"))
    schema = {
        "schema": dict(schema_id=ID, name="粵語拼音（輕量版）",
                       version=source["schema"]["version"], author=source["schema"]["author"]),
        "ascii_composer": {"switch_key": {"Shift_L": "commit_code", "Shift_R": "commit_code"}},
        "switches": source["switches"][:1],
        "engine": {
            "processors": ["ascii_composer", "speller", "selector", "navigator", "express_editor"],
            "segmentors": ["ascii_segmentor", "abc_segmentor", "fallback_segmentor"],
            "translators": ["script_translator"],
            "filters": ["uniquifier"],
        },
        "speller": source["speller"],
        "translator": dict(source["translator"], dictionary=ID),
    }
    text = (ROOT / "jyut6ping3.dict.yaml").read_text(encoding="utf-8")
    header, body = text.split("\n...\n", 1)
    meta = yaml.safe_load(header)
    meta["name"] = ID
    tables = meta.pop("import_tables")
    with ZipFile(target, "x", ZIP_DEFLATED) as out:
        out.writestr(ID + ".schema.yaml", yaml.safe_dump(schema, allow_unicode=True))
        with out.open(ID + ".dict.yaml", "w") as stream:
            stream.write(yaml.safe_dump(meta, explicit_start=True, explicit_end=True).encode())
            for name in tables:
                data = (ROOT / (name + ".dict.yaml")).read_text(encoding="utf-8")
                stream.write((data.split("\n...\n", 1)[1] + "\n").encode())
            stream.write(body.encode())
        for name in ("essay-cantonese.txt", "LICENSE-CC-BY", "LICENSE-ODbL", "LICENSE-jieba", "README.md"):
            out.write(ROOT / name, name)


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("zipfile", type=Path)
    build(parser.parse_args().zipfile)
