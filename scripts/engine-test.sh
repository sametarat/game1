#!/usr/bin/env bash
# In-engine map test (G10l): builds the place, publishes it ONLY to the Test place, runs
# tests/engine/map_test.luau there with Open Cloud Luau Execution and writes
# docs/MOTOR_TEST_RAPORU.md. Exit code != 0 when a check fails.
#
# Secrets: ROBLOX_API_KEY, ROBLOX_UNIVERSE_ID, ROBLOX_TEST_PLACE_ID from the environment, or
# else from ~/.config/oyun1/roblox.env (export lines, chmod 600). Without them the test is
# skipped with exit 0. The key is never printed.
set -euo pipefail
cd "$(dirname "$0")/.."

ENV_FILE="${HOME}/.config/oyun1/roblox.env"
if [[ -z "${ROBLOX_API_KEY:-}" || -z "${ROBLOX_UNIVERSE_ID:-}" || -z "${ROBLOX_TEST_PLACE_ID:-}" ]]; then
	if [[ -f "$ENV_FILE" ]]; then
		if [[ "$(stat -c '%a' "$ENV_FILE")" != "600" ]]; then
			echo "uyarı: $ENV_FILE izni 600 değil (chmod 600 önerilir)" >&2
		fi
		set +x
		# shellcheck disable=SC1090
		source "$ENV_FILE"
	fi
fi
if [[ -z "${ROBLOX_API_KEY:-}" || -z "${ROBLOX_UNIVERSE_ID:-}" || -z "${ROBLOX_TEST_PLACE_ID:-}" ]]; then
	echo "motor testi atlandı: anahtar yok"
	exit 0
fi
if ! [[ "$ROBLOX_UNIVERSE_ID" =~ ^[0-9]+$ && "$ROBLOX_TEST_PLACE_ID" =~ ^[0-9]+$ ]]; then
	echo "motor testi atlandı: ROBLOX_UNIVERSE_ID / ROBLOX_TEST_PLACE_ID sayı değil (henüz doldurulmamış)"
	exit 0
fi
# Safety: never the main game place.
if [[ -n "${ROBLOX_PLACE_ID:-}" && "${ROBLOX_PLACE_ID}" == "${ROBLOX_TEST_PLACE_ID}" ]]; then
	echo "HATA: ROBLOX_TEST_PLACE_ID asıl oyun place'i ile aynı; yayınlanmadı." >&2
	exit 2
fi

BUILD_DIR="$(mktemp -d)"
trap 'rm -rf "$BUILD_DIR"' EXIT
rojo build -o "$BUILD_DIR/test.rbxl" >/dev/null
export ROBLOX_API_KEY ROBLOX_UNIVERSE_ID ROBLOX_TEST_PLACE_ID
python3 -I scripts/engine_test.py "$BUILD_DIR/test.rbxl" tests/engine/map_test.luau docs/MOTOR_TEST_RAPORU.md
