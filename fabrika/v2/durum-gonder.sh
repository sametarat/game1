#!/usr/bin/env bash
# Status publisher (systemd timer, hourly, as root).
# Writes the factory status board plus each line's latest reports to the `durum` branch of the
# GitHub repo, so the planner can read them without anyone copying output by hand.
# The branch holds a single commit that is replaced every hour (no history noise in main).
set -uo pipefail

HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
CONF="$HERE/hatlar.conf"
PUSH_USER="${PUSH_USER:-dev}"
REMOTE="${REMOTE:-git@github.com:sametarat/game1.git}"
WORK="/home/$PUSH_USER/.fabrika-durum"

exec 9>/run/fabrika-durum.lock
flock -n 9 || exit 0

rm -rf "$WORK"
install -d -o "$PUSH_USER" -g "$PUSH_USER" "$WORK"

bash "$HERE/../durum.sh" >"$WORK/DURUM.txt" 2>&1
{
	echo
	echo "Zamanlayicilar:"
	systemctl list-timers 'fabrika-*' --no-pager 2>/dev/null | head -5
	echo
	echo "Son calistirici kayitlari:"
	journalctl -u fabrika-calistir.service --since '-6h' --no-pager -o cat 2>/dev/null | tail -15
} >>"$WORK/DURUM.txt"

# Copy each line's reports (read-only copies; secrets never live in these files).
while IFS='|' read -r name user dir; do
	[[ -z "$name" || "$name" == \#* ]] && continue
	mkdir -p "$WORK/$name"
	for f in docs/ILERLEME.md docs/MOTOR_TEST_RAPORU.md docs/INCELEME_RAPORU.md fikirler/FIKIRLER.md fikirler/TRENDLER.md; do
		[[ -f "$dir/$f" ]] && cp "$dir/$f" "$WORK/$name/$(basename "$f")"
	done
	sudo -u "$user" git -C "$dir" log --format='%h %ad %s' --date=format:'%d.%m %H:%M' -15 >"$WORK/$name/COMMITLER.txt" 2>/dev/null
	ls -t "/home/$user/.fabrika-log/"*.log 2>/dev/null | head -1 | xargs -r tail -c 4000 >"$WORK/$name/SON_CALISMA_LOG.txt"
done <"$CONF"

chown -R "$PUSH_USER:$PUSH_USER" "$WORK"
sudo -u "$PUSH_USER" -H bash -c "
	cd '$WORK' &&
	git init -q -b durum &&
	git add -A &&
	git -c user.name='fabrika' -c user.email='fabrika@localhost' commit -q -m 'Durum $(date '+%F %H:%M')' &&
	git push -q -f '$REMOTE' durum
"
