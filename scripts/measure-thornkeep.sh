#!/usr/bin/env bash
#
# Measure the speed of Thornkeep in fixed scenes and print the results as tables.
#
# Usage:
#   ./scripts/measure-thornkeep.sh [scene...]              On this computer, without a window
#   ./scripts/measure-thornkeep.sh user@host [scene...]    On a device with Romakase, over SSH
#
# Scenes: town forest raid cave giants spells menu. A content pack can add more.
# Without a name, the script measures all scenes. games/thornkeep/trial.lua has the scenes.
#
# On a device, the game runs from a new folder in /tmp with a save folder of its own.
# The script never changes the installed game or the saves. Close the game on the device first.
#
# Tables:
#   Time of a frame   time from one picture to the next. A picture that is ready early stays until the end of its frame.
#                     A late frame takes more than 1.25 times the normal time.
#   Work for a frame  time that the game needs before the picture is ready, and the time of each part of the game.
#                     "show" gives the picture to the display. "free" is work in the time that a frame leaves free.
#                     "processor" is the processor time of all threads, without the time of other programs.
#   Load of a frame   quads, new pictures of figures, and the shapes and the pixels of these pictures. The pixels are in
#                     units of 1000. "lowest budget" is the least number of shapes that the game had for new pictures.
#                     "lowest rate" is the least number of new pictures that a figure got in one second of movement.
#                     "longest wait" is the longest time without one, in frames. "MHz" is the clock of the processor.
#   Change since      an older run beside this run. All times grow when the clock is low or when other programs are busy.
#                     The script names the scenes that do not compare for this reason.
#                     "same frames" says that both runs moved all figures in the same way.
#
# Environment:
#   LENGTH    seconds of each scene (default: 10)
#   SIZE      width and height of the picture, such as 720x720. A list measures each size.
#             (default: the display of the device, or 640x480 on this computer)
#   OUT       folder for the reports and one picture of each scene
#             (default: out/thornkeep-trial/<date>)
#   AGAINST   folder of an older run. The script also prints the change since this run.
#   LOVE      LÖVE 11.5 on this computer (default: love)
#   SSH       command for the connection, such as "ssh -p 2222" (default: ssh)
#
# Examples:
#   ./scripts/measure-thornkeep.sh romakase@romakase.local
#   LENGTH=300 SIZE="640x480 720x720" ./scripts/measure-thornkeep.sh romakase@romakase.local raid giants
#
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
GAME="$ROOT/games/thornkeep"
OUT="${OUT:-$ROOT/out/thornkeep-trial/$(date +%Y%m%d-%H%M%S)}"
LENGTH="${LENGTH:-10}"
AGAINST="${AGAINST:-}"
read -ra ssh <<<"${SSH:-ssh}"

log() { printf '\033[1;35m==> measure-thornkeep:\033[0m %s\n' "$*" >&2; }
die() { printf '\033[1;31m==> measure-thornkeep:\033[0m %s\n' "$*" >&2; exit 1; }

host=""
scenes=()
for arg in "$@"; do
  case "$arg" in
    -h | --help) sed -n '3,/^set /{/^set /d;s/^# \{0,1\}//;p}' "${BASH_SOURCE[0]}"; exit 0 ;;
    *@*) [[ -z "$host" ]] || die "give one device at a time"; host="$arg" ;;
    *) [[ "$arg" =~ ^[a-z0-9_]+$ ]] || die "'$arg' is not the name of a scene or a device such as user@host"; scenes+=("$arg") ;;
  esac
done
((${#scenes[@]})) || scenes=(all)
list="$(IFS=,; echo "${scenes[*]}")"
[[ "$LENGTH" =~ ^[1-9][0-9]*$ ]] || die "LENGTH must be a number of seconds"
read -ra sizes <<<"${SIZE:-$([[ -n "$host" ]] && echo display || echo 640x480)}"
for size in "${sizes[@]}"; do
  [[ "$size" == display || "$size" =~ ^[0-9]+x[0-9]+$ ]] || die "SIZE must be such as 720x720, not '$size'"
done
[[ -z "$AGAINST" || -d "$AGAINST" ]] || die "no folder $AGAINST"
# A slow device needs more time than the scenes have. The limit ends a game that hangs.
limit=$((300 + (${#scenes[@]} + 12) * (LENGTH + 10) * 3))

TMP="$(mktemp -d)"
dir=""
job=""
remote() { "${ssh[@]}" -o ControlMaster=auto -o ControlPath="$TMP/ssh" -o ControlPersist=60 "$host" "$@"; }
cleanup() {
  [[ -z "$job" ]] || kill "$job" 2>/dev/null || true
  if [[ "$dir" == /tmp/thornkeep-trial.* ]]; then
    remote "[ ! -f $dir/pid ] || kill \$(cat $dir/pid) 2>/dev/null; rm -rf $dir" </dev/null || true
    "${ssh[@]}" -o ControlPath="$TMP/ssh" -O exit "$host" 2>/dev/null || true
  fi
  rm -rf "$TMP"
}
trap cleanup EXIT
trap 'exit 130' INT TERM

# Run the trial on the device and bring the report and the pictures back.
measure_device() {
  local size=$1 to=$2 status=0
  remote bash -s -- "$dir" "$list" "$LENGTH" "$size" "$limit" <<'SH' &
set -euo pipefail
dir=$1 list=$2 length=$3 size=$4 limit=$5
# A game gets its display and its settings from the launcher, so take the variables of the launcher.
while IFS= read -r -d '' pair; do
  if [[ "$pair" =~ ^[A-Za-z_][A-Za-z0-9_]*= ]]; then export "$pair" 2>/dev/null || true; fi
done <"/proc/$(pgrep -o -x romakase-ui)/environ"
# Under gamescope, the launcher loads a library into each game.
game=(love)
hooks="${ROMAKASE_LOVE_WINDOW:-/usr/lib/romakase/love-window.so}"
if [[ "${ROMAKASE_DISPLAY:-}" == gamescope && -f "$hooks" ]]; then game=(env LD_PRELOAD="$hooks" love); fi
rm -rf "$dir/out" "$dir/save"
mkdir -p "$dir/out" "$dir/save"
export XDG_DATA_HOME="$dir/save" THORNKEEP_TRIAL="$list" THORNKEEP_SECONDS="$length"
export THORNKEEP_REPORT="$dir/out/report.txt" THORNKEEP_PICTURE="$dir/out"
if [[ "$size" != display ]]; then export THORNKEEP_SIZE="$size"; fi
timeout "$limit" "${game[@]}" "$dir/game" >"$dir/out/log.txt" 2>&1 &
echo $! >"$dir/pid"
status=0
wait $! || status=$?
rm -f "$dir/pid"
exit "$status"
SH
  job=$!
  wait "$job" || status=$?
  job=""
  remote "[ ! -d $dir/out ] || tar -C $dir/out -cf - ." </dev/null | tar -C "$to" -xf - 2>/dev/null || true
  return "$status"
}
# Run the trial here. The clock of the game jumps over the waits, so a scene of 10 seconds takes less time.
measure_here() {
  local size=$1 to=$2 status=0
  rm -rf "$TMP/save"
  mkdir -p "$TMP/save"
  env SDL_VIDEODRIVER=offscreen SDL_AUDIODRIVER=dummy ALSOFT_DRIVERS=null XDG_DATA_HOME="$TMP/save" \
    THORNKEEP_TRIAL="$list" THORNKEEP_SECONDS="$LENGTH" THORNKEEP_SIZE="$size" THORNKEEP_FAST=1 \
    THORNKEEP_REPORT="$to/report.txt" THORNKEEP_PICTURE="$to" \
    timeout "$limit" "${LOVE:-love}" "$GAME" >"$to/log.txt" 2>&1 &
  job=$!
  wait "$job" || status=$?
  job=""
  return "$status"
}

# Print columns of a report as a table. Each argument after the report is a head, or a head and its column.
table() {
  local title=$1 report=$2 spec
  shift 2
  spec="$(IFS='|'; echo "$*")"
  awk -v title="$title" -v spec="scene|$spec" '
    BEGIN { n = split(spec, part, "|"); for (i = 1; i <= n; i++) { split(part[i], q, "="); head[i] = q[1]; name[i] = q[2] == "" ? q[1] : q[2] } }
    /^[#!]/ || !NF { next }
    !ready { for (i = 1; i <= NF; i++) at[$i] = i; ready = 1; next }
    { rows++; for (i = 1; i <= n; i++) cell[rows, i] = $(at[name[i]]) }
    END {
      if (!rows) exit
      for (i = 1; i <= n; i++) {
        w = length(head[i]); for (r = 1; r <= rows; r++) if (length(cell[r, i]) > w) w = length(cell[r, i])
        form[i] = i == 1 ? "%-" w "s" : "  %" w "s"
      }
      print "\n" title
      for (i = 1; i <= n; i++) printf form[i], head[i]
      print ""
      for (r = 1; r <= rows; r++) { for (i = 1; i <= n; i++) printf form[i], cell[r, i]; print "" }
    }' "$report"
}
# Join two reports to one that holds the change of each scene in both of them. An older report can have fewer columns.
# The same frames need up to 4 times as long at a low clock, so name the scenes where the clock or other programs decide.
change() {
  awk '
    function col(name) { return name in at ? $(at[name]) : "-" }
    BEGIN { n = split("work p99 late quads shapes pixels rate mhz others", names, " ") }
    FNR == 1 { file++; ready = 0 }
    /^[#!]/ || !NF { next }
    !ready { split("", at); for (i = 1; i <= NF; i++) at[$i] = i; ready = 1; next }
    file == 1 { cpu[$1] = col("cpu"); check[$1] = col("check"); frames[$1] = col("frames"); for (i = 1; i <= n; i++) old[$1, names[i]] = col(names[i]); next }
    $1 in cpu {
      if (!rows++) { printf "scene cpu0 cpu1 change"; for (i = 1; i <= n; i++) printf " %s0 %s1", names[i], names[i]; print " same" }
      printf "%s %s %s %s", $1, cpu[$1], col("cpu"), (cpu[$1] > 0 ? sprintf("%+.0f%%", (col("cpu") / cpu[$1] - 1) * 100) : "-")
      for (i = 1; i <= n; i++) printf " %s %s", old[$1, names[i]], col(names[i])
      if (frames[$1] != col("frames")) long = long " " $1
      print " " (frames[$1] != col("frames") ? "-" : check[$1] == col("check") ? "yes" : "no")
      a = old[$1, "mhz"] + 0; b = col("mhz") + 0
      if (a > b * 1.1 || b > a * 1.1 || old[$1, "others"] + 0 > 10 || col("others") + 0 > 10) apart = apart " " $1
    }
    END {
      if (long) print "! The older run has another LENGTH, so it shows other frames of these scenes:" long
      if (apart) print "! Do not compare the times of these scenes, because the clock differs or other programs are busy:" apart
    }' "$1" "$2"
}

if [[ -n "$host" ]]; then
  log "copying the game to $host"
  # A second game needs more memory than a handheld has, and it takes time from the first one.
  dir="$(remote bash -s <<'SH'
pgrep -x romakase-ui >/dev/null || { echo 'The launcher does not run on the device.' >&2; exit 1; }
if pgrep -x love >/dev/null || (($(pgrep -c -x romakase-ui) > 1)); then
  echo 'A game runs on the device. Close it first.' >&2
  exit 1
fi
mktemp -d /tmp/thornkeep-trial.XXXXXX
SH
  )" || die "cannot measure on $host"
  [[ "$dir" == /tmp/thornkeep-trial.* ]] || die "no folder in /tmp on $host"
  tar -C "$GAME" --exclude=screenshot.png -cf - . | remote "mkdir $dir/game && tar -C $dir/game -xf -"
else
  command -v "${LOVE:-love}" >/dev/null || die "LÖVE 11.5 is not here. Install it, set LOVE to the program, or give a device such as user@host."
fi

version="$(git -C "$ROOT" rev-parse --short HEAD 2>/dev/null || echo unknown)"
[[ -z "$(git -C "$ROOT" status --porcelain -- "$GAME" 2>/dev/null)" ]] || version+=" with local changes"
failed=0
for size in "${sizes[@]}"; do
  to="$OUT/$size"
  report="$to/report.txt"
  mkdir -p "$to"
  rm -f "$report"
  log "measuring ${scenes[*]} for ${LENGTH} s each, picture $size, ${host:-this computer}"
  status=0
  if [[ -n "$host" ]]; then measure_device "$size" "$to" || status=$?; else measure_here "$size" "$to" || status=$?; fi
  if [[ ! -s "$report" ]]; then
    [[ ! -s "$to/log.txt" ]] || tail -n 20 "$to/log.txt" >&2
    die "the game wrote no report"
  fi
  { sed -n 1p "$report"; echo "# version $version"; sed 1d "$report"; } >"$TMP/report"
  cp "$TMP/report" "$report"
  echo
  sed -n '/^# [a-z0-9_]*: /!s/^# //p' "$report" | grep -v '^\(stack traceback\|	\)' || true
  table 'Time of a frame in ms' "$report" frames seconds fps mean 95%=p95 99%=p99 longest=max late%=late 'in a row=row'
  table 'Work for a frame in ms' "$report" mean=work 95%=work95 99%=work99 longest=workmax rules figures scenery interface other show free processor=cpu
  # The rules have a goal of their own: a raid needs at most .7 ms for a frame on the laptop, and no frame more than 3 ms.
  table 'Rules for a frame in ms' "$report" mean=rules 99%=rules99 longest=rulesmax
  table 'Load of a frame' "$report" quads most=quadsmax shapes most=shapesmax pictures most=picturesmax pixels most=pixelsmax 'lowest budget=budget' 'lowest rate=rate' 'longest wait=wait' figures=seen MB=memory MHz=mhz 'other programs%=others'
  if [[ -n "$AGAINST" ]]; then
    old="$AGAINST/$size/report.txt"
    if [[ -s "$old" ]]; then
      change "$old" "$report" >"$TMP/change"
      table "Change since $AGAINST" "$TMP/change" MHz=mhz0 now=mhz1 processor=cpu0 now=cpu1 change work=work0 now=work1 'frame 99%=p990' now=p991 \
        late%=late0 now=late1 quads=quads0 now=quads1 shapes=shapes0 now=shapes1 pixels=pixels0 now=pixels1 'lowest rate=rate0' now=rate1 'same frames=same'
      sed -n 's/^! //p' "$TMP/change"
    else log "no report for $size in $AGAINST"; fi
  fi
  if grep -q '^!' "$report"; then
    printf '\nProblems\n'
    awk '
      /^! [a-z0-9_]*: other programs use / { sub(":", "", $2); names = names " " $2; if ($6 > most) most = $6 + 0; next }
      /^! / { print substr($0, 3) }
      END { if (names) print "Other programs use up to " most " percent of the processor. The times of these scenes do not count:" names }' "$report"
  fi
  if grep -q '^# [a-z0-9_]*: frame' "$report"; then
    printf '\nLongest late frame of each scene\n'
    awk '/^# [a-z0-9_]*: frame/ && !seen[$2]++ { print substr($0, 3) }' "$report"
  fi
  if ((status)); then failed=$status; log "the game ended with the code $status"; fi
done
echo
log "the reports and the pictures are in $OUT"
exit "$failed"
