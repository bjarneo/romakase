#!/usr/bin/env bash
#
# Measure a b2d game on a device with Romakase, over SSH, and bring the numbers back.
#
#   tools/device-speed.sh SLUG user@host "SCENE"...    pack the game for the handheld, then run each scene to its end
#   tools/device-speed.sh SLUG local "SCENE"...        the same scenes on this PC, at the size of the handheld
#
# A scene for this test ends alone and saves the file speed.txt, such as "speed 3" of hardpack.
# On the device it runs from a new folder in /tmp with its own saves, so the installed games and the saves stay as they are.
# It uses the screen of the device. Close the game there first. When somebody starts a game later, the test stops before its next scene.
#
# Files in OUT (default: out/speed/SLUG/<date>): speed.txt with one line for each scene, and heat.txt with the time, the temperatures,
# the clock of the processor, and the clock of the graphics chip every 2 seconds.
#
#   SSH   command for the connection, such as "ssh -p 2222" (default: ssh)
#
set -euo pipefail
HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
[[ $# -ge 3 ]] || { sed -n '3,17p' "${BASH_SOURCE[0]}" | sed 's/^# \{0,1\}//'; exit 1; }
slug=$1 host=$2; shift 2
OUT="${OUT:-$HERE/../out/speed/$slug/$(date +%Y%m%d-%H%M%S)-${host##*@}}"
read -ra ssh <<<"${SSH:-ssh}"
die() { echo "device-speed: $*" >&2; exit 1; }
TMP="$(mktemp -d)"; dir=""
remote() { "${ssh[@]}" -o ControlMaster=auto -o ControlPath="$TMP/ssh" -o ControlPersist=60 "$host" "$@"; }
cleanup() {
  if [[ "$dir" == /tmp/device-speed.* ]]; then
    remote "[ ! -f $dir/pid ] || kill \$(cat $dir/pid) 2>/dev/null; rm -rf $dir" </dev/null || true
    # A connection that was open before stays open.
    [[ "${ssh[*]}" == *ControlPath* ]] || "${ssh[@]}" -o ControlPath="$TMP/ssh" -O exit "$host" 2>/dev/null || true
  fi
  rm -rf "$TMP"
}
trap cleanup EXIT
trap 'exit 130' INT TERM

cat >"$TMP/run.sh" <<'SH'
set -uo pipefail
dir=$1; shift
ui="$(pgrep -o -x romakase-ui || true)"
if [[ -n "$ui" ]]; then
  # A game gets its display and its settings from the launcher, so take the variables of the launcher.
  while IFS= read -r -d '' pair; do
    if [[ "$pair" =~ ^[A-Za-z_][A-Za-z0-9_]*= ]]; then export "$pair" 2>/dev/null || true; fi
  done <"/proc/$ui/environ"
else
  export SDL_VIDEO_DRIVER=offscreen SDL_AUDIO_DRIVER=dummy B2D_SIZE=640x480 B2D_GL=es
fi
mkdir -p "$dir/out" "$dir/save"
heat() {
  while sleep 2; do
    line="$(date +%s)"
    for z in /sys/class/thermal/thermal_zone*; do [[ -r $z/temp ]] && line+=" $(cat "$z/type" 2>/dev/null)=$(cat "$z/temp" 2>/dev/null)"; done
    line+=" cpu=$(cat /sys/devices/system/cpu/cpu0/cpufreq/scaling_cur_freq 2>/dev/null)"
    for d in /sys/class/devfreq/*; do [[ -r $d/cur_freq ]] && line+=" ${d##*/}=$(cat "$d/cur_freq")"; done
    echo "$line"
  done
}
heat >"$dir/out/heat.txt" 2>/dev/null & watch=$!
trap 'kill $watch 2>/dev/null' EXIT
bad=0
for scene in "$@"; do
  # Somebody can start a game between two scenes. The test gives the screen to them then.
  if [[ -n "$ui" ]] && pgrep -f '^romakase-play|^love |^(/[^ ]*/|\./)?[^ /]+\.b2d$' >/dev/null; then echo "a game runs now, so the test stops before \"$scene\"" | tee -a "$dir/out/speed.txt"; exit 4; fi
  rm -rf "${dir:?}/save"; mkdir "$dir/save"
  XDG_DATA_HOME="$dir/save" RK_SAVE=1 RK_SCENE="$scene" timeout 400 "$dir/game" >"$dir/out/log.txt" 2>&1 &
  echo $! >"$dir/pid"
  wait $!; status=$?
  rm -f "$dir/pid"
  line="$(find "$dir/save" -name speed.txt -exec cat {} + 2>/dev/null)"
  if [[ -z "$line" ]]; then bad=1; line="no result, code $status: $(tail -c 300 "$dir/out/log.txt" | tr '\n' ' ')"; fi
  echo "$scene | $line" | tee -a "$dir/out/speed.txt"
done
exit $bad
SH

mkdir -p "$OUT"; OUT="$(cd "$OUT" && pwd)"
if [[ "$host" == local ]]; then
  "$HERE/tools/build.sh" "$slug" pack "$TMP/game" >/dev/null
  status=0; bash "$TMP/run.sh" "$TMP" "$@" || status=$?
  cp "$TMP/out/"* "$OUT/"
else
  "$HERE/tools/build.sh" "$slug" pack "$TMP/game" arm64 >/dev/null
  remote 'pgrep -o -x romakase-ui >/dev/null' </dev/null || die "the launcher does not run on $host"
  if remote 'pgrep -x romakase-play >/dev/null || pgrep -x love >/dev/null' </dev/null; then die "a game runs on $host. Close it first."; fi
  dir="$(remote 'mktemp -d /tmp/device-speed.XXXXXX' </dev/null)"
  [[ "$dir" == /tmp/device-speed.* ]] || die "no folder on $host"
  remote "cat >$dir/game && chmod +x $dir/game" <"$TMP/game"
  remote "cat >$dir/run.sh" <"$TMP/run.sh"
  words=""; for s in "$@"; do words+=" $(printf %q "$s")"; done
  status=0; remote "bash $dir/run.sh $dir$words" </dev/null || status=$?
  remote "tar -C $dir/out -cf - ." </dev/null | tar -C "$OUT" -xf -
fi
echo "the numbers are in $OUT"
exit $status
