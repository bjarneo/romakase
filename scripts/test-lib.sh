# shellcheck shell=bash
#
# Shared by the test scripts. It starts the calling script again in an Arch
# Linux container, then gives it the functions below.
#
# Environment:
#   ENGINE   docker | podman (default: docker if available)

if [[ "${1:-}" != --in-container ]]; then
  ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
  ENGINE="${ENGINE:-$(command -v docker >/dev/null && echo docker || echo podman)}"
  exec "$ENGINE" run --rm --privileged \
    -v "$ROOT:/src:ro" -v romakase-pacman-cache:/var/cache/pacman/pkg \
    "${ROMAKASE_BUILDER_IMAGE:-docker.io/library/archlinux:base-devel}" \
    bash "/src/scripts/$(basename "$0")" --in-container
fi

fails=0
ok() { printf 'PASS  %s\n' "$1"; }
bad() { printf 'FAIL  %s\n' "$1"; sed 's/^/      /' /tmp/out; fails=$((fails + 1)); }

# Compare the result of a command and a text in its output.
check() { # name, pass | fail, text, command...
  local name="$1" want="$2" text="$3" got=pass
  shift 3
  "$@" >/tmp/out 2>&1 || got=fail
  if [[ "$got" == "$want" && "$(</tmp/out)" == *"$text"* ]]; then ok "$name"; else bad "$name"; fi
}
# The same, as the launcher user.
expect() { check "$1" "$2" "$3" runuser -u romakase -- "${@:4}"; }

# Compare the text in a file.
same() { # name, file, text
  if [[ "$(cat "$2" 2>/dev/null)" == "$3" ]]; then
    ok "$1"
  else
    echo "$2: $(head -c 80 "$2" 2>&1)" >/tmp/out
    bad "$1"
  fi
}

finish() { echo "failures: $fails"; exit "$((fails > 0))"; }
