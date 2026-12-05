#!/usr/bin/env python3
"""Binds the product IDs from ~/oyunlar/urun-idleri.json (written by urunleri-olustur.py)
into src/shared/Config.luau (G12g). Checks every price against the game's own prices
(src/shared/Products.luau) and stops without writing anything on a mismatch.

Usage:  python3 scripts/urun-idlerini-bagla.py
Then run the usual checks (stylua, scripts/analyze.sh, lune run tests/run).
"""
import json
import re
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
IDS = Path.home() / "oyunlar" / "urun-idleri.json"
CONFIG = ROOT / "src" / "shared" / "Config.luau"
PRODUCTS = ROOT / "src" / "shared" / "Products.luau"

# urun-idleri.json key -> (Config table, Config key, expected kind)
MAP = {
    "FastCauldron": ("GamePassIds", "QuickBrew", "pass"),
    "IngredientPack": ("ProductIds", "IngredientPack", "product"),
    "GalaxyHat": ("ProductIds", "GalaxyHat", "product"),
    "GalaxyTrail": ("ProductIds", "GalaxyTrail", "product"),
    "GalaxyCape": ("ProductIds", "GalaxyCape", "product"),
    "GalaxyAura": ("ProductIds", "GalaxyAura", "product"),
    "GalaxyMixEffect": ("ProductIds", "GalaxyMix", "product"),
    "GalaxyFullSet": ("ProductIds", "GalaxySet", "product"),
}


def game_prices():
    src = PRODUCTS.read_text()
    pieces = dict(re.findall(r"(\w+) = (\d+)", re.search(r"PIECE_PRICES = \{([^}]*)\}", src).group(1)))
    return {
        "QuickBrew": int(re.search(r"QUICK_BREW = \{[^}]*price = (\d+)", src).group(1)),
        "IngredientPack": int(re.search(r"INGREDIENT_PACK = \{[^}]*price = (\d+)", src).group(1)),
        "GalaxyHat": int(pieces["Hat"]),
        "GalaxyTrail": int(pieces["Trail"]),
        "GalaxyCape": int(pieces["Back"]),
        "GalaxyAura": int(pieces["Aura"]),
        "GalaxyMix": int(pieces["MixEffect"]),
        "GalaxySet": int(re.search(r"SET_PRICE = (\d+)", src).group(1)),
    }


def main():
    if not IDS.exists():
        sys.exit(f"{IDS} yok: önce scripts/urunleri-olustur.py çalıştırılmalı (kullanıcı bekleniyor).")
    ids = json.loads(IDS.read_text())
    prices = game_prices()
    config = CONFIG.read_text()
    problems = []
    for json_key, (table, key, kind) in MAP.items():
        entry = ids.get(json_key)
        if not entry:
            problems.append(f"{json_key}: dosyada yok")
            continue
        if entry.get("kind") != kind:
            problems.append(f"{json_key}: tür {entry.get('kind')}, beklenen {kind}")
        if entry.get("price") != prices[key]:
            problems.append(f"{json_key}: fiyat {entry.get('price')}, oyundaki {prices[key]}")
        if not str(entry.get("id", "")).isdigit():
            problems.append(f"{json_key}: geçersiz id {entry.get('id')!r}")
    if problems:
        sys.exit("Bağlanmadı:\n  " + "\n  ".join(problems))
    for json_key, (table, key, _) in MAP.items():
        block = re.search(rf"Config\.{table} = \{{.*?\}}", config, re.S)
        new_block = re.sub(rf"(\n\t{key} = )\d+,", rf"\g<1>{ids[json_key]['id']},", block.group(0))
        config = config.replace(block.group(0), new_block)
    CONFIG.write_text(config)
    print("Bağlandı:", ", ".join(f"{k}={ids[j]['id']}" for j, (_, k, _) in MAP.items()))


if __name__ == "__main__":
    main()
