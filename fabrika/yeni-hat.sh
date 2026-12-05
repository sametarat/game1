#!/usr/bin/env bash
# Creates an isolated production line: a dedicated Linux user with its own
# home folder, a copy of a line template, Claude Code, and a git history.
#
# Usage:   sudo bash yeni-hat.sh <line-name> <template>
# Example: sudo bash yeni-hat.sh fikir fikir
#
# The new user has no password and no SSH login. Open it from the dev user:
#   sudo -iu <line-name>

set -euo pipefail

NAME="${1:-}"
TEMPLATE="${2:-}"
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
TEMPLATE_DIR="$SCRIPT_DIR/sablonlar/$TEMPLATE"

usage() {
	echo "Usage: sudo bash yeni-hat.sh <line-name> <template>"
	echo "Templates: $(ls "$SCRIPT_DIR/sablonlar" | tr '\n' ' ')"
	exit 1
}

if [[ $EUID -ne 0 ]]; then
	echo "Run this with sudo."
	exit 1
fi

if [[ ! "$NAME" =~ ^[a-z][a-z0-9-]{1,20}$ ]]; then
	echo "Line name must be 2-21 chars: lowercase letters, digits, '-', starting with a letter."
	usage
fi

if [[ -z "$TEMPLATE" || ! -d "$TEMPLATE_DIR" ]]; then
	echo "Unknown template: '$TEMPLATE'"
	usage
fi

if id "$NAME" &>/dev/null; then
	echo "User '$NAME' already exists. Nothing changed."
	exit 1
fi

for tool in curl git tmux; do
	command -v "$tool" >/dev/null || { echo "Missing tool: $tool (sudo apt install $tool)"; exit 1; }
done

echo "==> Creating user '$NAME' (no password, no SSH login)"
useradd --create-home --shell /bin/bash "$NAME"
passwd -l "$NAME" >/dev/null
chmod 750 "/home/$NAME"

echo "==> Copying template '$TEMPLATE' to /home/$NAME/hat"
install -d -o "$NAME" -g "$NAME" "/home/$NAME/hat"
cp -a "$TEMPLATE_DIR/." "/home/$NAME/hat/"
chown -R "$NAME:$NAME" "/home/$NAME/hat"

echo "==> Installing Claude Code for '$NAME'"
sudo -iu "$NAME" bash -c 'curl -fsSL https://claude.ai/install.sh | bash'
sudo -iu "$NAME" bash -c 'grep -q "\.local/bin" ~/.bashrc || echo "export PATH=\"\$HOME/.local/bin:\$PATH\"" >> ~/.bashrc'

echo "==> Starting git history"
sudo -iu "$NAME" bash -c 'cd ~/hat && git init -q -b main && git add -A && git -c user.name="'"$NAME"'" -c user.email="'"$NAME"'@localhost" commit -q -m "Hat kuruldu"'

cat <<EOF

Done. Line '$NAME' is ready.

Next steps (as the dev user):
  sudo -iu $NAME
  tmux new -s $NAME
  cd ~/hat
  claude            # first time: type /login and sign in
  # then tell the agent:  GOREV.md'yi oku ve uygula.

Detach from tmux with Ctrl+b then d. Come back later with:
  sudo -iu $NAME tmux attach -t $NAME
EOF
