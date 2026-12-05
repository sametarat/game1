"""Open Cloud runner for scripts/engine-test.sh (G10l). Standard library only.

0. Refuses to go on if the test place is the experience's start (root) place: the live game.
1. Publishes the built place to the TEST place (PATCH /assets/v1/assets/{placeId}, scope
   universe:publish) and waits for the operation.
2. Starts a Luau Execution task with the test script on that place
   (scope universe.place.luau-execution-session:write), polls it and reads its logs.
3. Writes the Markdown report. Exit 1 when any check failed, 3 on API errors.
The API key is only sent in the x-api-key header and never printed.
"""
import datetime
import json
import os
import sys
import time
import urllib.error
import urllib.request
import uuid

API = "https://apis.roblox.com"
KEY = os.environ["ROBLOX_API_KEY"]
UNIVERSE = os.environ["ROBLOX_UNIVERSE_ID"]
PLACE = os.environ["ROBLOX_TEST_PLACE_ID"]


class NoRedirect(urllib.request.HTTPRedirectHandler):
    """Never follow redirects: the x-api-key header must not travel to another host."""

    def redirect_request(self, req, fp, code, msg, headers, newurl):
        return None


OPENER = urllib.request.build_opener(NoRedirect)


def scrub(text):
    """Removes the key and the ids from anything that may end up in the committed report."""
    for secret, name in ((KEY, "<key>"), (UNIVERSE, "<universe>"), (PLACE, "<place>")):
        text = text.replace(secret, name)
    return text


def request(method, url, body=None, content_type=None, what="", auth=True):
    headers = {"x-api-key": KEY} if auth else {}
    if content_type:
        headers["Content-Type"] = content_type
    req = urllib.request.Request(url, data=body, method=method, headers=headers)
    for attempt in range(6):
        try:
            with OPENER.open(req, timeout=120) as resp:
                text = resp.read().decode("utf-8")
                return json.loads(text) if text else {}
        except urllib.error.HTTPError as e:
            detail = scrub(e.read().decode("utf-8", "replace")[:300])
            if e.code in (429, 503) and attempt < 5:
                time.sleep(2 ** attempt)
                continue
            raise SystemExit(f"API hatası {e.code} ({what or method}): {detail}") from None
    raise SystemExit(f"API: çok fazla yeniden deneme ({what or method})")


def guard_not_live_place():
    """The experience's start place is the live game: never publish there."""
    info = request(
        "GET", f"https://games.roblox.com/v1/games?universeIds={UNIVERSE}", what="universe bilgisi", auth=False
    )
    data = info.get("data") or []
    root = str(data[0].get("rootPlaceId")) if data else ""
    if not root:
        raise SystemExit("Deneyimin başlangıç place'i okunamadı; güvenlik için yayınlanmadı.")
    if root == PLACE:
        print("HATA: ROBLOX_TEST_PLACE_ID deneyimin başlangıç (canlı) place'i. Yayınlanmadı.", file=sys.stderr)
        sys.exit(2)


def publish(place_file):
    boundary = uuid.uuid4().hex
    meta = json.dumps({"assetId": int(PLACE), "assetType": "Place", "published": True})
    with open(place_file, "rb") as f:
        data = f.read()
    body = (
        f"--{boundary}\r\nContent-Disposition: form-data; name=\"request\"\r\n"
        f"Content-Type: application/json\r\n\r\n{meta}\r\n"
        f"--{boundary}\r\nContent-Disposition: form-data; name=\"fileContent\"; filename=\"test.rbxl\"\r\n"
        f"Content-Type: application/octet-stream\r\n\r\n"
    ).encode() + data + f"\r\n--{boundary}--\r\n".encode()
    op = request(
        "PATCH", f"{API}/assets/v1/assets/{PLACE}", body, f"multipart/form-data; boundary={boundary}", "yayınlama"
    )
    path = op.get("path", "")
    for _ in range(60):
        if op.get("done"):
            break
        time.sleep(2)
        op = request("GET", f"{API}/assets/v1/{path}", what="yayınlama durumu")
    if not op.get("done") or "error" in op:
        raise SystemExit("Yayınlama başarısız: " + scrub(json.dumps(op.get("error", op))[:300]))
    return op.get("response", {}).get("revisionId", "?")


def run_script(script):
    task = request(
        "POST",
        f"{API}/cloud/v2/universes/{UNIVERSE}/places/{PLACE}/luau-execution-session-tasks",
        json.dumps({"script": script, "timeout": "300s"}).encode(),
        "application/json",
        "Luau Execution görevi",
    )
    path = task["path"]
    for _ in range(200):
        if task.get("state") in ("COMPLETE", "FAILED", "CANCELLED"):
            break
        time.sleep(3)
        task = request("GET", f"{API}/cloud/v2/{path}", what="görev durumu")
    logs = []
    try:
        page = request("GET", f"{API}/cloud/v2/{path}/logs?view=FLAT", what="görev logları")
        for item in page.get("luauExecutionSessionTaskLogs", []):
            logs.extend(item.get("messages", []))
    except SystemExit as e:
        logs.append(f"(loglar alınamadı: {e})")
    return task, logs


def main():
    place_file, script_file, report_file = sys.argv[1:4]
    with open(script_file, encoding="utf-8") as f:
        script = f.read()
    print("[1/3] Başlangıç (canlı) place kontrolü…")
    guard_not_live_place()
    print("[2/3] Test place'e yayınlanıyor…")
    version = publish(place_file)
    print(f"Yayınlandı (sürüm {version}). [3/3] Luau Execution görevi gönderiliyor…")
    task, logs = run_script(script)
    state = task.get("state", "?")
    checks, failed = [], None
    if state == "COMPLETE":
        results = (task.get("output") or {}).get("results") or [{}]
        data = results[0] or {}
        checks = data.get("checks", [])
        failed = data.get("failed", sum(1 for c in checks if not c.get("ok")))
    now = datetime.datetime.now().strftime("%Y-%m-%d %H:%M")
    lines = [
        "# Motor içi harita testi raporu (G10l)",
        "",
        f"- **Tarih:** {now}",
        f"- **Test place sürümü:** {version}",
        f"- **Görev durumu:** {state}",
        f"- **Sonuç:** {'BAŞARILI' if failed == 0 else 'BAŞARISIZ'}"
        + (f" ({failed} başarısız kontrol)" if failed else ""),
        "",
        "`scripts/engine-test.sh` üretir; elle düzenleme.",
        "",
        "| Kontrol | Sonuç | Ayrıntı |",
        "|---|---|---|",
    ]
    for c in checks:
        detail = str(c.get("detail", "")).replace("|", "/").replace("\n", " ")
        lines.append(f"| {c.get('name')} | {'✅' if c.get('ok') else '❌'} | {detail} |")
    if state != "COMPLETE":
        err = task.get("error") or {}
        lines += ["", f"**Görev hatası:** `{err.get('code', '')}` " + scrub(str(err.get("message", "")))]
    if logs:
        lines += ["", "## Log", "", "```"] + [scrub(str(l)) for l in logs[-200:]] + ["```"]
    with open(report_file, "w", encoding="utf-8") as f:
        f.write("\n".join(lines) + "\n")
    # Results and logs on screen too (scrubbed like the report).
    print(f"\nGörev durumu: {state}")
    for c in checks:
        print(f"  {'OK  ' if c.get('ok') else 'FAIL'} {c.get('name')}  {scrub(str(c.get('detail', '')))}")
    if state != "COMPLETE":
        err = task.get("error") or {}
        print("Görev hatası:", err.get("code", ""), scrub(str(err.get("message", ""))))
    if logs:
        print("\n--- log (son 60 satır) ---")
        for line in logs[-60:]:
            print(scrub(str(line)))
    print(f"\nRapor: {report_file} — durum {state}, başarısız {failed}")
    if state != "COMPLETE":
        sys.exit(3)
    sys.exit(1 if failed else 0)


if __name__ == "__main__":
    main()
