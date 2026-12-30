#!/usr/bin/env bash
# Build one b2d game of this folder, and run it or take pictures of it.
#
# Usage:
#   tools/build.sh SLUG                     build the program in work/b2d/SLUG/game
#   tools/build.sh SLUG run                 build it, then play it
#   tools/build.sh SLUG art                 make data/art.png and data/art.txt from art/
#   tools/build.sh SLUG art NAME            make only the sheet NAME, for a game with more than one
#   tools/build.sh SLUG shot N OUT.png      build it, then save frame N without a window
#   tools/build.sh SLUG sheet N OUT.jpg     build it, then save one sheet with 12 pictures of N frames
#   tools/build.sh SLUG pack OUT.b2d        build for all PCs, and put data/ in the program
#   tools/build.sh SLUG pack OUT.b2d arm64  the same for the Anbernic H700 handhelds, on a PC
#   tools/build.sh SLUG apk OUT.apk [...]   make an Android app. More options go to tools/android.py of b2d, such as --version 1.1 --number 2
#
# The ARM build needs clang, bubblewrap and the folder B2D_ARM with `arm-cc` and `sys`, the headers and
# libraries of the ARM system. The guide of b2d explains both: docs/sharing.md, "Handhelds and other ARM computers".
#
# The Android app needs a game with b2d v0.10.0 or later, Java, and the Android SDK with its NDK at ANDROID_HOME.
# b2d explains it in docs/android.md. art/icon.png is its icon, and the first line of art/icon.txt is the colour behind it.
#
# A game with the file art/engine uses the release of b2d that is in it. All others use v0.9.0.
#
# SCENE=name goes to the game, which can start there for a test. SIZE=640x480 is the screen of the handheld.
# Each game builds in its own folder, so builds of different games can run at the same time.
set -euo pipefail

HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
CACHE="$HOME/.cache/romakase-b2d"
export PATH="$CACHE/blood:$PATH"
slug="${1:?Usage: tools/build.sh SLUG [run|art|shot|sheet|pack|apk]}"
what="${2:-build}"
game="$HERE/$slug"
arm="${B2D_ARM:-$HOME/.cache/arm-build}"
target=x86_64
[[ $what == pack ]] && target="${4:-x86_64}"
[[ $target == x86_64 || $target == arm64 ]] || { echo "unknown processor: $target" >&2; exit 1; }
work="$HERE/../work/b2d/$slug"
[[ $target == arm64 ]] && work="$HERE/../work/b2d-arm/$slug"
[[ -f "$game/src/main.blood" || $what == art ]] || { echo "no such game: $slug" >&2; exit 1; }

if [[ $what == art ]]; then
  exec "$CACHE/venv/bin/python" "$HERE/tools/atlas.py" "$game" 2 ${3:+"$3"}
fi

[[ $what == apk ]] && work="$HERE/../work/b2d-android/$slug"
if [[ $what == pack || $what == apk ]]; then out="$(realpath -m "${3:?name the file}")"; fi
mkdir -p "$work/rk"
rsync -a --delete "$game/src" "$work/"
rsync -a --delete "$HERE/shared/src" "$work/rk/"
ln -sfn "$game/data" "$work/data"
put() { cmp -s - "$1" <<<"$2" || { printf '%s\n' "$2" >"$1"; rm -f "$work/package.lock"; }; }
# A game with the file art/engine_3d uses the 3D part of b2d, which has no release yet: a copy in the cache.
members='".", "rk"'
tag=v0.9.0
[[ -f "$game/art/engine" ]] && read -r tag <"$game/art/engine"
engine="source: .Git { url: \"https://github.com/bjarneo/b2d.git\", tag: \"$tag\" }, "
if [[ -f "$game/art/engine_3d" ]]; then
  mkdir -p "$work/b2d"
  rsync -a --delete --exclude .git --exclude examples --exclude tests --exclude bench --exclude site --exclude docs --exclude workspace.blood --exclude package.lock "${B2D_3D:-$CACHE/b2d-3d}/" "$work/b2d/"
  members='".", "rk", "b2d"'
  engine=''
fi
put "$work/workspace.blood" "Workspace { members: [$members] }"
put "$work/rk/package.blood" "Package {
    name: \"rk\"
    src: \"src\"
    caps: [.Env]
    deps: [
        Dep { name: \"b2d\", ${engine}caps: [], allow_ffi: true }
    ]
}"
put "$work/package.blood" "Package {
    name: \"game\"
    src: \"src\"
    entry: \"game.main\"
    caps: [.Env]
    deps: [
        Dep { name: \"b2d\", ${engine}caps: [], allow_ffi: true }
        Dep { name: \"rk\", allow_ffi: true, caps: [.Env] }
    ]
}"
cd "$work"
[[ -f package.lock ]] || blood pkg lock >/dev/null
if [[ $what == apk ]]; then
  # The app has the files under the same names as the game loads them, so they lie beside the program here.
  tool="$CACHE/android-$tag.py"
  [[ -s "$tool" ]] || { curl -fsSL -o "$tool.part" "https://github.com/bjarneo/b2d/raw/$tag/tools/android.py" && mv "$tool.part" "$tool"; }
  rsync -a "$game/data/" "$work/"
  files=()
  for f in "$game"/data/*; do files+=(--files "$(basename "$f")"); done
  [[ -f "$game/art/icon.png" ]] && files+=(--icon "$game/art/icon.png")
  [[ -f "$game/art/icon.txt" ]] && files+=(--color "$(head -1 "$game/art/icon.txt")")
  name="$(sed -n 's/^name: *//p' "$game/meta.yml" | tr -d '"')"
  exec python3 "$tool" game.main "${files[@]}" --name "$name" --id "org.b2d.$slug" -o "$out" "${@:4}"
fi
if [[ $what == pack && $target == arm64 ]]; then
  # The compiler reads the headers at /usr/include, so the build sees the ones of the ARM system there.
  bwrap --dev-bind / / --bind "$arm/sys/usr/include" /usr/include --chdir "$PWD" \
    --setenv BLOOD_CC "$arm/arm-cc" --setenv BLOOD_CPU cortex-a53 \
    blood build game.main --target linux-arm64 --release -o "$work/game-pack"
  data="$game/data"
  if [[ -f "$game/art/half_on_arm" ]]; then
    # This game has many pictures. The handhelds have a small screen and little memory, so half the size is enough.
    data="$work/half"
    "$CACHE/venv/bin/python" "$HERE/tools/half.py" "$game/data" "${data:?}"
  fi
  exec "$HERE/tools/pack.py" "$work/game-pack" "$data" "$out"
elif [[ $what == pack ]]; then
  BLOOD_CPU=generic blood build game.main --release -o "$work/game-pack"
  exec "$HERE/tools/pack.py" "$work/game-pack" "$game/data" "$out"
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
