#!/usr/bin/env bash
# Build one b2d game of this folder, and run it or take pictures of it.
#
# Usage:
#   tools/build.sh SLUG                     build the program in work/b2d/SLUG/game
#   tools/build.sh SLUG run                 build it, then play it
#   tools/build.sh SLUG art                 make data/art.png and data/art.txt from art/
#   tools/build.sh SLUG shot N OUT.png      build it, then save frame N without a window
#   tools/build.sh SLUG sheet N OUT.jpg     build it, then save one sheet with 12 pictures of N frames
#   tools/build.sh SLUG pack OUT.b2d        build for all PCs, and put data/ in the program
#
# SCENE=name goes to the game, which can start there for a test. SIZE=640x480 is the screen of the handheld.
# Each game builds in its own folder, so builds of different games can run at the same time.
set -euo pipefail

HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
CACHE="$HOME/.cache/romakase-b2d"
export PATH="$CACHE/blood:$PATH"
slug="${1:?Usage: tools/build.sh SLUG [run|art|shot|sheet|pack]}"
what="${2:-build}"
game="$HERE/$slug"
work="$HERE/../work/b2d/$slug"
[[ -f "$game/src/main.blood" || $what == art ]] || { echo "no such game: $slug" >&2; exit 1; }

if [[ $what == art ]]; then
  exec "$CACHE/venv/bin/python" "$HERE/tools/atlas.py" "$game"
fi

mkdir -p "$work/rk"
rsync -a --delete "$game/src" "$work/"
rsync -a --delete "$HERE/shared/src" "$work/rk/"
ln -sfn "$game/data" "$work/data"
put() { cmp -s - "$1" <<<"$2" || printf '%s\n' "$2" >"$1"; }
put "$work/workspace.blood" 'Workspace { members: [".", "rk"] }'
put "$work/rk/package.blood" 'Package {
    name: "rk"
    src: "src"
    caps: [.Env]
    deps: [
        Dep { name: "b2d", source: .Git { url: "https://github.com/bjarneo/b2d.git", tag: "v0.8.0" }, caps: [], allow_ffi: true }
    ]
}'
put "$work/package.blood" "Package {
    name: \"game\"
    src: \"src\"
    entry: \"game.main\"
    caps: [.Env]
    deps: [
        Dep { name: \"b2d\", source: .Git { url: \"https://github.com/bjarneo/b2d.git\", tag: \"v0.8.0\" }, caps: [], allow_ffi: true }
        Dep { name: \"rk\", allow_ffi: true, caps: [.Env] }
    ]
}"
cd "$work"
[[ -f package.lock ]] || blood pkg lock >/dev/null
if [[ $what == pack ]]; then
  BLOOD_CPU=generic blood build game.main --release -o "$work/game-pack"
  exec "$HERE/tools/pack.py" "$work/game-pack" "$game/data" "${3:?name the file}"
fi
blood build game.main --release -o "$work/game"
cd "$game/data"
quiet=(env RK_SCENE="${SCENE:-}" B2D_SIZE="${SIZE:-1280x720}" SDL_VIDEO_DRIVER=offscreen SDL_AUDIO_DRIVER=dummy timeout 100)
case "$what" in
  build) ;;
  run) RK_SCENE="${SCENE:-}" exec "$work/game" ;;
  shot) "${quiet[@]}" env B2D_SHOT="$3:$4" "$work/game" ;;
  sheet)
    "${quiet[@]}" env B2D_SIZE="${SIZE:-640x360}" B2D_FILM="$3:/dev/stdout" "$work/game" |
      ffmpeg -v error -y -i - -vf "select=not(mod(n+1\,$(($3 / 12)))),tile=3x4" -frames:v 1 "$4" ;;
  *) echo "unknown: $what" >&2; exit 1 ;;
esac
