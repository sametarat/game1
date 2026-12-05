#!/usr/bin/env bash
# Installs Factory v2 on the VPS (run once with sudo, from a fresh clone of the repo):
#   - /opt/fabrika: the scripts
#   - fabrika-calistir.timer: every 30 min, starts headless Claude runs for lines with work
#   - fabrika-durum.timer: hourly, publishes the status board to the `durum` branch
#   - rojo-oyun1.service: Rojo live sync that starts on boot
# Safe to run again: it replaces the scripts and units with the new versions.
set -euo pipefail

if [[ $EUID -ne 0 ]]; then
	echo "Run this with sudo."
	exit 1
fi

SRC="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
DEST=/opt/fabrika

echo "==> Copying scripts to $DEST"
install -d "$DEST/v2"
install -m 755 "$SRC/../durum.sh" "$DEST/durum.sh"
install -m 755 "$SRC/hat-calistir.sh" "$SRC/durum-gonder.sh" "$DEST/v2/"
if [[ ! -f "$DEST/v2/hatlar.conf" ]]; then
	install -m 644 "$SRC/hatlar.conf" "$DEST/v2/hatlar.conf"
else
	echo "    keeping existing $DEST/v2/hatlar.conf"
fi

echo "==> Writing systemd units"
cat >/etc/systemd/system/fabrika-calistir.service <<EOF
[Unit]
Description=Fabrika: start Claude on lines that have work
[Service]
Type=oneshot
ExecStart=/bin/bash $DEST/v2/hat-calistir.sh
EOF

cat >/etc/systemd/system/fabrika-calistir.timer <<EOF
[Unit]
Description=Fabrika runner every 30 minutes
[Timer]
OnBootSec=3min
OnUnitActiveSec=30min
Persistent=true
[Install]
WantedBy=timers.target
EOF

cat >/etc/systemd/system/fabrika-durum.service <<EOF
[Unit]
Description=Fabrika: publish status board to GitHub
[Service]
Type=oneshot
ExecStart=/bin/bash $DEST/v2/durum-gonder.sh
EOF

cat >/etc/systemd/system/fabrika-durum.timer <<EOF
[Unit]
Description=Fabrika status every hour
[Timer]
OnBootSec=5min
OnUnitActiveSec=1h
Persistent=true
[Install]
WantedBy=timers.target
EOF

ROJO="$(sudo -iu dev bash -lc 'command -v rojo' || true)"
if [[ -n "$ROJO" ]]; then
	cat >/etc/systemd/system/rojo-oyun1.service <<EOF
[Unit]
Description=Rojo live sync for oyun1
After=network-online.target
[Service]
User=dev
WorkingDirectory=/home/dev/oyunlar/oyun1
ExecStart=$ROJO serve default.project.json --port 34872
Restart=on-failure
RestartSec=10
[Install]
WantedBy=multi-user.target
EOF
else
	echo "    rojo not found for user dev; skipped rojo-oyun1.service"
fi

systemctl daemon-reload
systemctl enable --now fabrika-calistir.timer fabrika-durum.timer
if [[ -n "$ROJO" ]]; then
	systemctl enable rojo-oyun1.service
	if ss -ltn 2>/dev/null | grep -q ':34872 '; then
		echo "    Rojo already runs on port 34872 (tmux). The service will take over after the next reboot."
	else
		systemctl start rojo-oyun1.service
	fi
fi

echo "==> First status push"
systemctl start fabrika-durum.service || echo "    status push failed; check: journalctl -u fabrika-durum.service"

cat <<EOF

Factory v2 is installed.
  Status:        systemctl list-timers 'fabrika-*'
  Runner log:    journalctl -u fabrika-calistir.service -n 30
  Agent logs:    ~/.fabrika-log/ (in each line user's home)
  Lines:         $DEST/v2/hatlar.conf
A line starts working when its repo contains .fabrika/CALISTIR (the planner commits it).
Do not open a second interactive Claude in a line's folder while the runner manages it.
EOF
