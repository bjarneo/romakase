#!/usr/bin/env bash
# Run a Romakase LÖVE game locally on the host.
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

exec love "$GAME_DIR"
