#!/usr/bin/env bash
# Factory runner (systemd timer, every 30 minutes, as root).
# For each line in hatlar.conf: pull the repo; if it holds .fabrika/CALISTIR and no Claude is
# already working in that folder, start one headless Claude run for that line.
# At most MAX_PARALLEL lines run at once, so the shared Claude usage limit is not burned in parallel.
set -uo pipefail

HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
CONF="$HERE/hatlar.conf"
MAX_PARALLEL="${MAX_PARALLEL:-1}"
MAX_HOURS="${MAX_HOURS:-4}"

exec 9>/run/fabrika-calistir.lock
flock -n 9 || exit 0

log() { echo "$(date '+%F %T') $*"; }

# PIDs of Claude processes owned by $1 whose working folder is $2 (empty: any folder).
claude_pids() {
	local user="$1" dir="${2:-}"
	for pid in $(pgrep -u "$user" -x claude 2>/dev/null); do
		if [[ -z "$dir" || "$(readlink -f "/proc/$pid/cwd" 2>/dev/null)" == "$dir"* ]]; then
			echo "$pid"
		fi
	done
}

running_lines=0
while IFS='|' read -r name user dir; do
	[[ -z "$name" || "$name" == \#* ]] && continue
	if [[ -n "$(claude_pids "$user" "$dir")" ]]; then
		running_lines=$((running_lines + 1))
	fi
done <"$CONF"

PROMPT='Fabrika otomatik çalıştırıcısı seni başlattı; kimse ekranı izlemiyor.
1. git pull --rebase yap.
2. Görev kuyruğunu oku (docs/YAPILACAKLAR.md, yoksa GOREV.md). Tamamlanmamış ilk görevden başlayarak görevleri sırayla, onay beklemeden yap. CLAUDE.md kurallarına (testler, analiz, commit, push) her adımda uy.
3. "DUR" başlıklı bir maddeye gelince: özetini docs/ILERLEME.md dosyasına yaz, .fabrika/CALISTIR dosyasını sil, commit + push yap ve bitir.
4. Kullanıcının kararı ya da elle bir işi olmadan ilerleyemiyorsan: docs/ILERLEME.md dosyasına "## KULLANICIYA SORU" başlığıyla kısa ve net yaz, .fabrika/CALISTIR dosyasını sil, commit + push yap ve bitir.
5. Kullanım limitine takılırsan yaptığın kadarını commit + push yap; çalıştırıcı seni sonra yeniden başlatır.'

while IFS='|' read -r name user dir; do
	[[ -z "$name" || "$name" == \#* ]] && continue
	if [[ ! -d "$dir" ]]; then
		log "$name: folder missing ($dir), skipped"
		continue
	fi

	# Fresh tasks arrive through git; a folder without a remote is used as it is.
	if sudo -u "$user" git -C "$dir" remote get-url origin &>/dev/null; then
		if [[ -z "$(sudo -u "$user" git -C "$dir" status --porcelain 2>/dev/null)" ]]; then
			sudo -u "$user" -H git -C "$dir" pull -q --rebase 2>&1 | sed "s/^/$name pull: /"
		fi
	fi

	[[ -f "$dir/.fabrika/CALISTIR" ]] || continue
	if [[ -n "$(claude_pids "$user" "$dir")" ]]; then
		continue # already working (interactive or headless)
	fi
	if ((running_lines >= MAX_PARALLEL)); then
		log "$name: has work, waiting for a free slot"
		continue
	fi

	logdir="/home/$user/.fabrika-log"
	install -d -o "$user" -g "$user" "$logdir"
	logfile="$logdir/$name-$(date '+%F-%H%M').log"
	promptfile="$logdir/prompt.txt"
	printf '%s\n' "$PROMPT" >"$promptfile"
	chown "$user:$user" "$promptfile"
	log "$name: starting Claude (log: $logfile)"
	# A transient unit of its own, so the run outlives this oneshot service.
	systemd-run --quiet --collect --unit="fabrika-$name-$(date +%s)" \
		-p User="$user" -p WorkingDirectory="$dir" --setenv=HOME="/home/$user" \
		/bin/bash -lc "timeout ${MAX_HOURS}h claude -p \"\$(cat '$promptfile')\" --permission-mode auto >>'$logfile' 2>&1"
	running_lines=$((running_lines + 1))
done <"$CONF"
