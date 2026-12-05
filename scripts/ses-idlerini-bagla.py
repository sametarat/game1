#!/usr/bin/env python3
"""Binds the tonal sound kit (G14d): reads ~/oyunlar/ses-idleri.json (key -> asset id, written by
scripts/ses-seti/yukle.py) and puts each id into src/shared/SoundCatalog.luau as the ONLY id
of that key (the old library sounds of that key are removed). Keys missing from the catalog
stop the script without writing anything. Then the tables in docs/SES.md are updated too.

Since G16c the UI and reward sounds are studio library recordings (SoundCatalog.STUDIO); the
synthetic kit ids in the json are archived and skipped. Only the main theme (music.*) is bound.

Usage:  python3 scripts/ses-idlerini-bagla.py
"""
import json
import re
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
IDS = Path.home() / "oyunlar" / "ses-idleri.json"
CATALOG = ROOT / "src" / "shared" / "SoundCatalog.luau"
SES = ROOT / "docs" / "SES.md"


def main():
    if not IDS.exists():
        sys.exit(f"{IDS} yok: önce scripts/ses-seti/yukle.py çalıştırılmalı (kullanıcı bekleniyor).")
    ids = json.loads(IDS.read_text())
    ids = {k: v for k, v in ids.items() if k.startswith("music.")}  # G16c: kit ids archived
    src = CATALOG.read_text()
    problems = []
    for key, asset in ids.items():
        if not str(asset).isdigit():
            problems.append(f"{key}: geçersiz id {asset!r}")
            continue
        # ["key"] = entry(<group>, <volume>, { ...ids... }, ...  (one line or split by stylua)
        pattern = re.compile(r'(\["' + re.escape(key) + r'"\] = entry\(\s*"[A-Za-z]+",\s*[0-9.]+,\s*)\{[^}]*\}', re.S)
        if not pattern.search(src):
            problems.append(f"{key}: SoundCatalog'da yok")
            continue
        src = pattern.sub(lambda m: m.group(1) + '{ "rbxassetid://' + str(asset) + '" }', src, count=1)
    if problems:
        sys.exit("Bağlanmadı:\n  " + "\n  ".join(problems))
    CATALOG.write_text(src)
    doc = SES.read_text()
    lines = []
    for line in doc.split("\n"):
        m = re.match(r"^\| `([^`]+)` \|", line)
        if m and m.group(1) in ids:
            cells = line.split(" | ")
            cells[-1] = f"{ids[m.group(1)]} (ton seti) |"
            line = " | ".join(cells)
        lines.append(line)
    SES.write_text("\n".join(lines))
    print(f"Bağlandı: {len(ids)} ses ({', '.join(sorted(ids))})")


if __name__ == "__main__":
    main()
