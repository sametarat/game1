#!/usr/bin/env bash
# Factory status board: one screen with every production line on this VPS.
# Read-only. Usage: sudo bash durum.sh
set -uo pipefail

if [[ $EUID -ne 0 ]]; then
	echo "Run this with sudo."
	exit 1
fi

line() { printf '%*s\n' 60 '' | tr ' ' '-'; }

for home in /home/*; do
	user="$(basename "$home")"
	id "$user" &>/dev/null || continue

	repos=()
	[[ -d "$home/hat/.git" ]] && repos+=("$home/hat")
	for d in "$home"/oyunlar/*; do
		[[ -d "$d/.git" ]] && repos+=("$d")
	done
	[[ ${#repos[@]} -eq 0 ]] && continue

	line
	echo "HAT: $user"
	sessions="$(sudo -u "$user" tmux ls 2>/dev/null | cut -d: -f1 | tr '\n' ' ')"
	echo "  tmux oturumlari: ${sessions:-YOK}"
	agents="$(pgrep -u "$user" -x claude | wc -l)"
	echo "  calisan Claude: $agents"

	for repo in "${repos[@]}"; do
		echo "  [$repo]"
		sudo -u "$user" git -C "$repo" log --format='    %h %ar  %s' -3 2>/dev/null
		changed="$(sudo -u "$user" git -C "$repo" status --porcelain 2>/dev/null | wc -l)"
		echo "    commit edilmemis dosya: $changed"
		# The last "waiting for the user" notes, if the line keeps them.
		for f in docs/ILERLEME.md fikirler/FIKIRLER.md; do
			if [[ -f "$repo/$f" ]]; then
				echo "    $f (son guncelleme: $(date -r "$repo/$f" '+%d.%m %H:%M'))"
			fi
		done
	done
done
line
echo "Bellek: $(free -h | awk '/Mem:/ {print $3 " / " $2}')   Disk: $(df -h / | awk 'NR==2 {print $3 " / " $2}')"
