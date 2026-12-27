#!/usr/bin/env bash
# Put a sound or a piece of music in a game, with an even loudness, and note where it comes from.
#
# Usage: tools/sound.sh SLUG NAME sfx|music FILE [START [LENGTH]] [-- MORE FFMPEG FILTERS]
#   tools/sound.sh sumo hit sfx 37-hitspunches/x.wav
#   tools/sound.sh sumo song music black-diamond/Black_Diamond.mp3 0 90
#
# FILE is a path in ~/.cache/romakase-b2d/sounds. INDEX.txt there lists each file with its length and loudness.
# The result is SLUG/data/NAME.ogg. SLUG/sounds.txt keeps the source, for the list of credits.
set -euo pipefail
here="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
lib="$HOME/.cache/romakase-b2d/sounds"
slug="$1" name="$2" kind="$3" file="$4"; shift 4
from=0 long="" more=""
if [[ $# -gt 0 && $1 != -- ]]; then from="$1"; shift; fi
if [[ $# -gt 0 && $1 != -- ]]; then long="$1"; shift; fi
if [[ $# -gt 0 ]]; then shift; more=",$*"; fi
mkdir -p "$here/$slug/data"
out="$here/$slug/data/$name.ogg"
cut=(-ss "$from"); [[ -z $long ]] || cut+=(-t "$long")
if [[ $kind == music ]]; then
  ffmpeg -v error -y "${cut[@]}" -i "$lib/$file" -vn -map_metadata -1 -af "loudnorm=I=-19:TP=-2${more}" -ar 44100 -ac 2 -c:a libvorbis -q:a 2.5 "$out"
else
  trim="silenceremove=start_periods=1:start_threshold=-50dB${more}"
  peak="$(ffmpeg -hide_banner "${cut[@]}" -i "$lib/$file" -vn -af "$trim,volumedetect" -f null - 2>&1 | sed -n 's/.*max_volume: \(.*\) dB/\1/p')"
  gain="$(awk -v p="${peak:-0}" 'BEGIN { print -2 - p }')"
  ffmpeg -v error -y "${cut[@]}" -i "$lib/$file" -vn -map_metadata -1 -af "$trim,volume=${gain}dB" -ar 44100 -ac 1 -c:a libvorbis -q:a 4 "$out"
fi
page="${file%%/*}"
line="$(grep -F "$page |" "$lib/SOURCES.txt" | head -n1)"
list="$here/$slug/sounds.txt"
exec 9>>"$list"
flock 9 # sounds can be made in parallel
{ grep -v "^$name |" "$list" || true; echo "$name | https://opengameart.org/content/${line:-$page | ?}"; } | sort >"$out.txt"
cat "$out.txt" >"$list"
rm "$out.txt"
printf '%s  %s KB\n' "$out" "$(($(stat -c %s "$out") / 1024))"
