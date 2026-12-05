#!/usr/bin/env python3
"""Creates the first-launch store products of Mix Anything through Open Cloud.

Reads ROBLOX_API_KEY and ROBLOX_UNIVERSE_ID from the environment or from
~/.config/oyun1/roblox.env. Safe to run again: a product whose name already exists
is not created twice. Writes the resulting IDs to ~/oyunlar/urun-idleri.json
(outside the repo; the IDs are not secret, the key never leaves this machine).

Needs these API key permissions on the experience:
  developer-product:read, developer-product:write, game-pass:read, game-pass:write

Usage:  python3 scripts/urunleri-olustur.py          (creates products)
        python3 scripts/urunleri-olustur.py --dry    (only shows what it would do)
"""

import json
import os
import sys
import urllib.error
import urllib.request
import uuid
from pathlib import Path

HERE = Path(__file__).resolve().parent
ICONS = HERE.parent / "assets" / "urunler"
OUT = Path.home() / "oyunlar" / "urun-idleri.json"
API = "https://apis.roblox.com"

# key: (kind, name, price in Robux, description, icon file)
PRODUCTS = [
    ("FastCauldron", "pass", "Fast Cauldron", 99,
     "Your mixes brew much faster. Forever.", "hizli-kazan.png"),
    ("IngredientPack", "product", "Ingredient Pack", 25,
     "Get 1 of each of the 10 ingredients right away.", "malzeme-paketi.png"),
    ("GalaxyHat", "product", "Galaxy Hat", 29,
     "A starry wizard hat. Cosmetic only, yours forever.", "galaksi-sapka.png"),
    ("GalaxyTrail", "product", "Galaxy Trail", 39,
     "Leave a sparkling galaxy trail when you run. Cosmetic only, yours forever.", "galaksi-iz.png"),
    ("GalaxyCape", "product", "Galaxy Cape", 49,
     "A flowing cape full of stars. Cosmetic only, yours forever.", "galaksi-pelerin.png"),
    ("GalaxyAura", "product", "Galaxy Aura", 69,
     "Glowing galaxy rings around you. Cosmetic only, yours forever.", "galaksi-aura.png"),
    ("GalaxyMixEffect", "product", "Galaxy Mix Effect", 79,
     "Your cauldron bursts in a purple galaxy when you mix. Cosmetic only, yours forever.", "galaksi-mix-efekti.png"),
    ("GalaxyFullSet", "product", "Galaxy Full Set", 179,
     "All 5 Galaxy items: hat, cape, aura, trail and mix effect (265 if bought one by one).", "galaksi-set.png"),
]


def load_env():
    env_file = Path.home() / ".config" / "oyun1" / "roblox.env"
    if env_file.exists():
        for line in env_file.read_text().splitlines():
            line = line.strip()
            if line.startswith("export "):
                key, _, value = line[len("export "):].partition("=")
                os.environ.setdefault(key.strip(), value.strip().strip('"'))
    key = os.environ.get("ROBLOX_API_KEY", "")
    universe = os.environ.get("ROBLOX_UNIVERSE_ID", "")
    if not key or not universe.isdigit():
        sys.exit("ROBLOX_API_KEY / ROBLOX_UNIVERSE_ID missing (see ~/.config/oyun1/roblox.env).")
    return key, universe


def request(method, url, key, fields=None, file_field=None):
    headers = {"x-api-key": key}
    body = None
    if fields is not None:
        boundary = uuid.uuid4().hex
        parts = []
        for name, value in fields.items():
            parts.append(f'--{boundary}\r\nContent-Disposition: form-data; name="{name}"\r\n\r\n{value}\r\n'.encode())
        if file_field:
            name, path = file_field
            parts.append(
                f'--{boundary}\r\nContent-Disposition: form-data; name="{name}"; filename="{path.name}"\r\n'
                f"Content-Type: image/png\r\n\r\n".encode() + path.read_bytes() + b"\r\n"
            )
        parts.append(f"--{boundary}--\r\n".encode())
        body = b"".join(parts)
        headers["Content-Type"] = f"multipart/form-data; boundary={boundary}"
    req = urllib.request.Request(url, data=body, method=method, headers=headers)
    try:
        with urllib.request.urlopen(req, timeout=60) as resp:
            return json.loads(resp.read() or b"{}")
    except urllib.error.HTTPError as err:
        detail = err.read().decode(errors="replace")[:300]
        sys.exit(f"{method} {url.split('?')[0]} -> HTTP {err.code}: {detail}")


def list_all(url, key, items_field, id_field):
    found, token = {}, ""
    while True:
        page = request("GET", f"{url}?pageSize=50" + (f"&pageToken={token}" if token else ""), key)
        for item in page.get(items_field, []):
            found[item.get("name")] = item.get(id_field)
        token = page.get("nextPageToken") or ""
        if not token:
            return found


def main():
    dry = "--dry" in sys.argv
    key, universe = load_env()
    base_pass = f"{API}/game-passes/v1/universes/{universe}/game-passes"
    base_prod = f"{API}/developer-products/v2/universes/{universe}/developer-products"

    existing_pass = list_all(f"{base_pass}/creator", key, "gamePasses", "gamePassId")
    existing_prod = list_all(f"{base_prod}/creator", key, "developerProducts", "productId")

    ids = json.loads(OUT.read_text()) if OUT.exists() else {}
    for code, kind, name, price, desc, icon in PRODUCTS:
        existing = existing_pass if kind == "pass" else existing_prod
        if name in existing:
            ids[code] = {"kind": kind, "id": existing[name], "price": price}
            print(f"exists   {kind:7} {name:18} id={existing[name]}")
            continue
        if dry:
            print(f"would create {kind:7} {name:18} {price} R$")
            continue
        fields = {"name": name, "description": desc, "isForSale": "true", "price": str(price)}
        result = request("POST", base_pass if kind == "pass" else base_prod, key, fields, ("imageFile", ICONS / icon))
        new_id = result.get("gamePassId") if kind == "pass" else result.get("productId")
        ids[code] = {"kind": kind, "id": new_id, "price": price}
        print(f"created  {kind:7} {name:18} id={new_id}")

    if not dry:
        OUT.parent.mkdir(parents=True, exist_ok=True)
        OUT.write_text(json.dumps(ids, indent=2))
        print(f"\nIDs saved to {OUT}")


if __name__ == "__main__":
    main()
