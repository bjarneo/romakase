#!/usr/bin/env bash
# Pack and run a Romakase TIC-80 game locally on the host.
#
# Usage:
#   ./scripts/play-game.sh games/<slug>
#   ./scripts/play-game.sh --validate
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
PACK="$ROOT/scripts/pack-tic.py"

if [[ "${1:-}" == "--validate" ]]; then
  exec python3 "$PACK" validate "$ROOT/games"
fi

GAME_DIR="${1:-}"
if [[ -z "$GAME_DIR" || ! -d "$GAME_DIR" ]]; then
  echo "Usage: $0 games/<slug> | --validate" >&2
  exit 1
fi

if [[ -f "$GAME_DIR/main.lua" ]]; then
  if command -v love >/dev/null; then
    exec love "$GAME_DIR"
  fi
  echo "play-game: $GAME_DIR is a LÖVE 2D game; install 'love' to run locally or test in QEMU." >&2
  exit 1
fi

TMP="$(mktemp -d)"
trap 'rm -rf "$TMP"' EXIT

SLUG="$(basename "$GAME_DIR")"
CART="$TMP/$SLUG.tic"
python3 "$PACK" pack "$GAME_DIR" "$CART"

if command -v retroarch >/dev/null; then
  CORE="${TIC80_CORE:-}"
  if [[ -z "$CORE" ]]; then
    for candidate in \
      /usr/lib/libretro/tic80_libretro.so \
      "$HOME/.config/retroarch/cores/tic80_libretro.so" \
      "$ROOT/work/makepkg/build/libretro-tic80/src/build/bin/tic80_libretro.so"; do
      if [[ -f "$candidate" ]]; then
        CORE="$candidate"
        break
      fi
    done
  fi
  if [[ -n "$CORE" ]]; then
    exec retroarch -L "$CORE" "$CART"
  fi
fi

if command -v tic80 >/dev/null; then
  exec tic80 --fs="$TMP" --cmd="load $SLUG.tic & run"
fi

echo "play-game: packed $CART, but neither retroarch+tic80_libretro.so nor tic80 is installed." >&2
echo "Install retroarch + libretro-tic80 (or tic80), or test inside QEMU via ./scripts/run-qemu.sh." >&2
exit 1
