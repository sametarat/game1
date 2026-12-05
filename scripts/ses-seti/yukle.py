#!/usr/bin/env python3
"""Uploads the tonal sound kit (assets/sesler/*.ogg) to Roblox through Open Cloud.

Reads ROBLOX_API_KEY from the environment or ~/.config/oyun1/roblox.env. The key needs the
"assets" API system with asset:read and asset:write. Safe to run again: sounds already in
~/oyunlar/ses-idleri.json are skipped. Writes key -> asset id to that file (outside the repo).

Usage:  python3 scripts/ses-seti/yukle.py          (uploads)
        python3 scripts/ses-seti/yukle.py --dry    (only lists)
"""

import json
import os
import sys
import time
import urllib.error
import urllib.request
import uuid
from pathlib import Path

KIT = Path(__file__).resolve().parents[2] / "assets" / "sesler"
OUT = Path.home() / "oyunlar" / "ses-idleri.json"
API = "https://apis.roblox.com"


def load_key():
    env_file = Path.home() / ".config" / "oyun1" / "roblox.env"
    if env_file.exists():
        for line in env_file.read_text().splitlines():
            line = line.strip()
            if line.startswith("export "):
                k, _, v = line[len("export "):].partition("=")
                os.environ.setdefault(k.strip(), v.strip().strip('"'))
    key = os.environ.get("ROBLOX_API_KEY", "")
    if not key:
        sys.exit("ROBLOX_API_KEY missing (see ~/.config/oyun1/roblox.env).")
    return key


def call(method, url, key=None, body=None, headers=None):
    h = dict(headers or {})
    if key:
        h["x-api-key"] = key
    req = urllib.request.Request(url, data=body, method=method, headers=h)
    try:
        with urllib.request.urlopen(req, timeout=60) as resp:
            return json.loads(resp.read() or b"{}")
    except urllib.error.HTTPError as err:
        sys.exit(f"{method} {url.split('?')[0]} -> HTTP {err.code}: {err.read().decode(errors='replace')[:300]}")


def owner_user_id(key):
    info = call("POST", f"{API}/api-keys/v1/introspect", body=json.dumps({"apiKey": key}).encode(),
                headers={"Content-Type": "application/json"})
    uid = info.get("authorizedUserId")
    if not uid:
        sys.exit("Could not read the key owner's user id.")
    return uid


def upload(key, user_id, name, path):
    boundary = uuid.uuid4().hex
    request = json.dumps({
        "assetType": "Audio",
        "displayName": f"MixAnything {name}",
        "description": "Mix Anything sound kit",
        "creationContext": {"creator": {"userId": str(user_id)}},
    })
    body = (
        f'--{boundary}\r\nContent-Disposition: form-data; name="request"\r\n\r\n{request}\r\n'
        f'--{boundary}\r\nContent-Disposition: form-data; name="fileContent"; filename="{path.name}"\r\n'
        f"Content-Type: audio/ogg\r\n\r\n"
    ).encode() + path.read_bytes() + f"\r\n--{boundary}--\r\n".encode()
    op = call("POST", f"{API}/assets/v1/assets", key, body,
              {"Content-Type": f"multipart/form-data; boundary={boundary}"})
    path_ = op.get("path", "")
    for _ in range(30):
        if op.get("done"):
            return (op.get("response") or {}).get("assetId")
        time.sleep(2)
        op = call("GET", f"{API}/assets/v1/{path_}", key)
    return None


def main():
    dry = "--dry" in sys.argv
    key = load_key()
    done = json.loads(OUT.read_text()) if OUT.exists() else {}
    files = sorted(p for p in KIT.glob("*.ogg"))
    user_id = None if dry else owner_user_id(key)
    for path in files:
        name = path.stem
        if name in done:
            print(f"exists   {name:18} id={done[name]}")
            continue
        if dry:
            print(f"would upload {name}")
            continue
        asset_id = upload(key, user_id, name, path)
        if not asset_id:
            print(f"pending  {name:18} (still processing; run again later)")
            continue
        done[name] = asset_id
        OUT.parent.mkdir(parents=True, exist_ok=True)
        OUT.write_text(json.dumps(done, indent=2))
        print(f"uploaded {name:18} id={asset_id}")
    if not dry:
        print(f"\nIDs saved to {OUT}")


if __name__ == "__main__":
    main()
