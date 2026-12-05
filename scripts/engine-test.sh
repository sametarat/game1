#!/usr/bin/env bash
{ set +x; } 2>/dev/null # never trace: the key must not reach the terminal or a log
# In-engine map test (G10l): builds the place, uploads it as a Saved (unpublished) version ONLY to the Test place, runs
# tests/engine/map_test.luau there with Open Cloud Luau Execution and writes
# docs/MOTOR_TEST_RAPORU.md. Exit code != 0 when a check fails.
#
# Secrets: ROBLOX_API_KEY, ROBLOX_UNIVERSE_ID, ROBLOX_TEST_PLACE_ID from the environment, or
# else from ~/.config/oyun1/roblox.env (export lines, chmod 600). Without them the test is
# skipped with exit 0. The key is never printed (checks below never expand it).
set -euo pipefail
cd "$(dirname "$0")/.."

have_all() {
	[[ -n "${ROBLOX_API_KEY:+x}" && -n "${ROBLOX_UNIVERSE_ID:+x}" && -n "${ROBLOX_TEST_PLACE_ID:+x}" ]]
}

ENV_FILE="${HOME}/.config/oyun1/roblox.env"
if ! have_all && [[ -f "$ENV_FILE" ]]; then
	# Only a private file of this user is read (it is executed by `source`).
	if [[ "$(stat -c '%U' "$ENV_FILE")" != "$(id -un)" || "$(stat -c '%a' "$ENV_FILE")" != "600" ]]; then
		echo "HATA: $ENV_FILE sana ait ve izni 600 olmalı (chmod 600). Okunmadı." >&2
		exit 2
	fi
	# shellcheck disable=SC1090
	source "$ENV_FILE"
fi
if ! have_all; then
	echo "motor testi atlandı: anahtar yok"
	exit 0
fi
if ! [[ "$ROBLOX_UNIVERSE_ID" =~ ^[0-9]+$ && "$ROBLOX_TEST_PLACE_ID" =~ ^[0-9]+$ ]]; then
	echo "motor testi atlandı: ROBLOX_UNIVERSE_ID / ROBLOX_TEST_PLACE_ID sayı değil (henüz doldurulmamış)"
	exit 0
fi

# The test build marks Workspace with IsTestPlace (DataService then uses a separate store).
PROJECT=".engine-test.project.json"
BUILD_DIR="$(mktemp -d)"
trap 'rm -rf "$BUILD_DIR" "$PROJECT"' EXIT
python3 -I - "$PROJECT" <<'PY'
import json, sys
d = json.load(open("default.project.json"))
d["tree"]["Workspace"].setdefault("$attributes", {})["IsTestPlace"] = True
json.dump(d, open(sys.argv[1], "w"), indent=2)
PY
rojo build "$PROJECT" -o "$BUILD_DIR/test.rbxl" >/dev/null
export ROBLOX_API_KEY ROBLOX_UNIVERSE_ID ROBLOX_TEST_PLACE_ID
python3 -I scripts/engine_test.py "$BUILD_DIR/test.rbxl" tests/engine/map_test.luau docs/MOTOR_TEST_RAPORU.md
