#!/usr/bin/env bash
#
# Run the extreme test of Norn on a device with Romakase, over SSH, and bring the numbers back.
#
# Usage:
#   ./scripts/stress-thornkeep.sh user@host
#
# The title screen first prepares the game, which can take a minute on a handheld. The test then takes about 75 seconds.
# It runs from a new folder in /tmp with a save folder of its own, so it never changes the installed game or the saves.
# Close the game on the device first.
#
# Files in OUT:
#   report.txt   the results, as the last card shows them
#   frames.txt   the time and the work of each frame, and the load of the device about two times in one second
#
# Environment:
#   OUT   folder for the files (default: out/thornkeep-extreme/<date>)
#   SSH   command for the connection, such as "ssh -p 2222" (default: ssh)
#
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
OUT="${OUT:-$ROOT/out/thornkeep-extreme/$(date +%Y%m%d-%H%M%S)}"
read -ra ssh <<<"${SSH:-ssh}"
log() { printf '\033[1;35m==> stress-thornkeep:\033[0m %s\n' "$*" >&2; }
die() { printf '\033[1;31m==> stress-thornkeep:\033[0m %s\n' "$*" >&2; exit 1; }
case "${1:-}" in
  -h | --help) sed -n '3,/^set /{/^set /d;s/^# \{0,1\}//;p}' "${BASH_SOURCE[0]}"; exit 0 ;;
  *@*) host=$1 ;;
  *) die "give a device such as user@host" ;;
esac

TMP="$(mktemp -d)"
dir=""
remote() { "${ssh[@]}" -o ControlMaster=auto -o ControlPath="$TMP/ssh" -o ControlPersist=60 "$host" "$@"; }
cleanup() {
  if [[ "$dir" == /tmp/thornkeep-extreme.* ]]; then
    remote "[ ! -f $dir/pid ] || kill \$(cat $dir/pid) 2>/dev/null; rm -rf $dir" </dev/null || true
    "${ssh[@]}" -o ControlPath="$TMP/ssh" -O exit "$host" 2>/dev/null || true
  fi
  rm -rf "$TMP"
}
trap cleanup EXIT
trap 'exit 130' INT TERM

remote 'pgrep -o -x romakase-ui >/dev/null' </dev/null || die "the launcher does not run on $host"
if remote 'pgrep -x love >/dev/null || pgrep -x romakase-play >/dev/null' </dev/null; then die "a game runs on $host. Close it first."; fi
dir="$(remote 'mktemp -d /tmp/thornkeep-extreme.XXXXXX' </dev/null)"
[[ "$dir" == /tmp/thornkeep-extreme.* ]] || die "no folder on $host"
log "copying the game to $host"
tar -C "$ROOT/games" -czf - thornkeep | remote "tar -C $dir -xzf -"
log "the test starts after the work of the title screen and runs for about 75 seconds"
status=0
remote bash -s -- "$dir" <<'SH' || status=$?
set -euo pipefail
dir=$1
# A game gets its display and its settings from the launcher, so take the variables of the launcher.
while IFS= read -r -d '' pair; do
  if [[ "$pair" =~ ^[A-Za-z_][A-Za-z0-9_]*= ]]; then export "$pair" 2>/dev/null || true; fi
done <"/proc/$(pgrep -o -x romakase-ui)/environ"
game=(love)
hooks="${ROMAKASE_LOVE_WINDOW:-/usr/lib/romakase/love-window.so}"
if [[ "${ROMAKASE_DISPLAY:-}" == gamescope && -f "$hooks" ]]; then game=(env LD_PRELOAD="$hooks" love); fi
mkdir -p "$dir/out" "$dir/save"
export XDG_DATA_HOME="$dir/save" THORNKEEP_EXTREME=1 THORNKEEP_EXTREME_LOG="$dir/out/frames.txt"
timeout 400 "${game[@]}" "$dir/thornkeep" >"$dir/out/report.txt" 2>&1 &
echo $! >"$dir/pid"
status=0
wait $! || status=$?
rm -f "$dir/pid"
exit "$status"
SH
mkdir -p "$OUT"
remote "tar -C $dir/out -cf - ." </dev/null | tar -C "$OUT" -xf -
cat "$OUT/report.txt"
((status == 0)) || die "the test stopped with the code $status"
[[ -s "$OUT/frames.txt" ]] || die "the test did not come to its end"
log "the numbers are in $OUT"
