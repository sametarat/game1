#!/usr/bin/env bash
# Type-check / lint src with luau-lsp and the Roblox type definitions.
# Needs luau-lsp (install once: `rokit add --global JohnnyMorganz/luau-lsp`) and rojo.
set -euo pipefail
cd "$(dirname "$0")/.."

if ! command -v luau-lsp >/dev/null 2>&1; then
	echo "luau-lsp not found. Install it with: rokit add --global JohnnyMorganz/luau-lsp" >&2
	exit 2
fi

CACHE=".luau-lsp"
mkdir -p "$CACHE"
DEFS="$CACHE/globalTypes.d.luau"
if [ ! -f "$DEFS" ] || [ -n "$(find "$DEFS" -mtime +7 2>/dev/null)" ]; then
	# Roblox API type definitions maintained by the luau-lsp project (a .d.luau text file).
	curl -fsSL -o "$DEFS" \
		https://raw.githubusercontent.com/JohnnyMorganz/luau-lsp/main/scripts/globalTypes.d.luau
fi

# The sourcemap lets luau-lsp resolve `script.Parent.X` / `ReplicatedStorage.Shared.X` requires.
rojo sourcemap default.project.json --output sourcemap.json

luau-lsp analyze \
	--definitions="$DEFS" \
	--sourcemap=sourcemap.json \
	--ignore="ServerPackages/**" \
	src
