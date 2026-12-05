#!/usr/bin/env bash
# Factory status board: every production line on this VPS on one screen.
# Read-only.
#   sudo bash durum.sh          one snapshot
#   sudo bash durum.sh --canli  live board, refreshes every 5 s (Ctrl+C to quit)
set -uo pipefail

if [[ $EUID -ne 0 ]]; then
	echo "Run this with sudo."
	exit 1
fi

B=$'\e[1m'; D=$'\e[2m'; G=$'\e[32m'; Y=$'\e[33m'; R=$'\e[31m'; C=$'\e[36m'; N=$'\e[0m'
line() { printf "${D}%*s${N}\n" 72 '' | tr ' ' '-'; }

# Progress bar: bar <done> <total>
bar() {
	local done=$1 total=$2 width=30 fill pct
	((total == 0)) && { echo "-"; return; }
	pct=$((done * 100 / total))
	fill=$((done * width / total))
	printf "${G}%s${D}%s${N} %3d%% (%d/%d)" "$(printf '%*s' "$fill" '' | tr ' ' '#')" \
		"$(printf '%*s' $((width - fill)) '' | tr ' ' '.')" "$pct" "$done" "$total"
}

# Queue progress of a repo: task ids in the queue file, and which of them have
# a commit whose subject starts with that id (the agent's own commits).
queue_status() {
	local user=$1 repo=$2 qfile ids done_ids total=0 done=0 current="" id
	if [[ -f "$repo/docs/YAPILACAKLAR.md" ]]; then
		qfile="$repo/docs/YAPILACAKLAR.md"
		ids=$(grep -oE '^## G[0-9]+[a-z]?' "$qfile" | awk '{print $2}')
	elif [[ -f "$repo/GOREV.md" ]]; then
		qfile="$repo/GOREV.md"
		ids=$(grep -oE '^# G(ö|o)rev F[0-9]+' "$qfile" | grep -oE 'F[0-9]+')
	else
		return
	fi
	# Planner commits (the queue writer, noreply@anthropic.com) are not finished work.
	done_ids=$(sudo -u "$user" git -C "$repo" log --format='%ae %s' 2>/dev/null |
		grep -v '^noreply@anthropic.com ' | cut -d' ' -f2- |
		grep -oE '^(G[0-9]+[a-z]?|F[0-9]+)\b' | sort -u)
	# Older tasks may have been finished without an id in the commit subject, so
	# everything before the last finished task counts as done.
	local all=() i last=-1
	for id in $ids; do all+=("$id"); done
	total=${#all[@]}
	for i in "${!all[@]}"; do
		grep -qx "${all[$i]}" <<<"$done_ids" && last=$i
	done
	done=$((last + 1))
	for ((i = last + 1; i < total; i++)); do
		if ! grep -qx "${all[$i]}" <<<"$done_ids"; then
			current=${all[$i]}
			break
		fi
		done=$((done + 1))
	done
	local title=""
	[[ -n "$current" ]] && title=$(grep -m1 -E "^#+ (G(ö|o)rev )?$current\b" "$qfile" | sed -E 's/^#+ //')
	echo "    Kuyruk:   $(bar "$done" "$total")"
	if [[ -n "$current" ]]; then
		echo "    Sıradaki: ${B}${title:0:64}${N}"
	else
		echo "    Sıradaki: ${G}kuyruk bitti${N}"
	fi
}

# State of the agent in a repo: working when files changed in the last 3 minutes.
agent_state() {
	local user=$1 repo=$2 newest now age
	newest=$(sudo -u "$user" git -C "$repo" status --porcelain 2>/dev/null | awk '{print $NF}' |
		while read -r f; do [[ -e "$repo/$f" ]] && stat -c %Y "$repo/$f"; done | sort -n | tail -1)
	now=$(date +%s)
	if [[ -n "$newest" ]] && ((now - newest < 180)); then
		echo "${G}● ÇALIŞIYOR${N} (son değişiklik $((now - newest)) sn önce)"
	elif [[ -n "$newest" ]]; then
		age=$(((now - newest) / 60))
		echo "${Y}● BEKLİYOR${N} (kaydedilmemiş iş var, $age dk hareketsiz)"
	else
		echo "${D}● BOŞTA${N} (kaydedilmemiş iş yok)"
	fi
}

snapshot() {
	echo "${B}FABRİKA DURUMU${N}  $(date '+%d.%m %H:%M:%S')"
	for home in /home/*; do
		local user repos=() d
		user="$(basename "$home")"
		id "$user" &>/dev/null || continue
		[[ -d "$home/hat/.git" ]] && repos+=("$home/hat")
		for d in "$home"/oyunlar/*; do
			[[ -d "$d/.git" ]] && repos+=("$d")
		done
		[[ ${#repos[@]} -eq 0 ]] && continue

		line
		local sessions agents
		sessions="$(sudo -u "$user" tmux ls 2>/dev/null | cut -d: -f1 | tr '\n' ' ')"
		agents="$(pgrep -u "$user" -x claude | wc -l)"
		echo "${B}${C}KULLANICI: $user${N}   tmux: ${sessions:-yok}   çalışan Claude: $agents"

		for repo in "${repos[@]}"; do
			echo "  ${B}$(basename "$repo")${N}  $(agent_state "$user" "$repo")"
			queue_status "$user" "$repo"
			echo "    Son commit: $(sudo -u "$user" git -C "$repo" log --format='%s (%ar)' -1 2>/dev/null | cut -c1-70)"
		done

		# What each agent is doing right now: the last lines of its tmux screen.
		local s
		for s in $sessions; do
			[[ "$s" == rojo ]] && continue
			echo "  ${D}[$s ekranı]${N}"
			sudo -u "$user" tmux capture-pane -p -t "$s" 2>/dev/null |
				sed -E 's/[│╭╮╰╯─]+//g; s/^[[:space:]]+//' | grep -vE '^\s*$|^>|bypass|shift\+tab|\? for' |
				tail -3 | cut -c1-90 | sed 's/^/      /'
		done
	done
	line
	local rojo="${R}KAPALI${N}"
	pgrep -f "rojo serve" >/dev/null && rojo="${G}açık${N}"
	echo "Rojo: $rojo   Bellek: $(free -h | awk '/Mem:/ {print $3 " / " $2}')   Disk: $(df -h / | awk 'NR==2 {print $3 " / " $2}')   Yük: $(cut -d' ' -f1 /proc/loadavg)"
}

if [[ "${1:-}" == "--canli" ]]; then
	trap 'tput cnorm; exit' INT
	tput civis
	while true; do
		out="$(snapshot)"
		clear
		echo "$out"
		echo "${D}Her 5 sn'de yenilenir. Çıkmak için Ctrl+C.${N}"
		sleep 5
	done
else
	snapshot
fi
