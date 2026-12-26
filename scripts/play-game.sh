#!/usr/bin/env bash
# Run a Romakase game locally on the host. A LÖVE game starts from its folder.
# A b2d game is downloaded one time, with the version and the checksum of the package.
#
# Usage:
#   ./scripts/play-game.sh games/<slug>
#   ./scripts/play-game.sh --validate
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
PACK="$ROOT/scripts/pack-games.py"

if [[ "${1:-}" == "--validate" ]]; then
  exec python3 "$PACK" validate "$ROOT/games"
fi

GAME_DIR="${1:-}"
if [[ -z "$GAME_DIR" || ! -d "$GAME_DIR" ]]; then
  echo "Usage: $0 games/<slug> | --validate" >&2
  exit 1
fi

if ! grep -qx 'engine: b2d' "$GAME_DIR/meta.yml"; then
  exec love "$GAME_DIR"
fi

slug="$(basename "$GAME_DIR")"
# shellcheck source=/dev/null
source "$ROOT/packages/romakase-games/PKGBUILD"
declare -n files="source_$(uname -m)" sums="sha256sums_$(uname -m)"
for i in "${!files[@]}"; do
  [[ "${files[i]}" == "$slug-"* ]] || continue
  game="$ROOT/work/b2d-games/${files[i]%%::*}"
  if ! sha256sum --check --status <<<"${sums[i]}  $game" 2>/dev/null; then
    mkdir -p "${game%/*}"
    curl -fL --progress-bar -o "$game.part" "${files[i]#*::}"
    sha256sum --check --status <<<"${sums[i]}  $game.part" || { echo "wrong checksum: $game.part" >&2; exit 1; }
    mv "$game.part" "$game"
  fi
  chmod +x "$game"
  exec "$game"
done
echo "$slug has no b2d file for $(uname -m)" >&2
exit 1
