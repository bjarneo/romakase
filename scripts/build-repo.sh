#!/usr/bin/env bash
#
# Build every PKGBUILD in packages/ into the local [romakase] repo (out/repo).
#
# Usage: ./scripts/build-repo.sh [package...]
#
# Must run as a regular user (makepkg refuses root). makepkg uses sudo to
# install build dependencies, including packages from this repo that other
# local packages depend on (e.g. freeimage for emulationstation-de).
#
# Environment:
#   FORCE=1          rebuild packages even if out/repo already has them
#   ROMAKASE_WORK    scratch directory (default: <repo>/work)
#
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
PKG_SRC="$ROOT/packages"
REPO_DIR="$ROOT/out/repo"
REPO_DB="$REPO_DIR/romakase.db.tar.zst"
WORK="${ROMAKASE_WORK:-$ROOT/work}"

log() { printf '\033[1;35m==> build-repo:\033[0m %s\n' "$*"; }
die() { printf '\033[1;31m==> build-repo:\033[0m %s\n' "$*" >&2; exit 1; }

[[ $EUID -ne 0 ]] || die "run as a non-root user (makepkg refuses to run as root)"
command -v makepkg >/dev/null || die "makepkg not found (install base-devel)"
command -v repo-add >/dev/null || die "repo-add not found (install pacman)"

mkdir -p "$REPO_DIR" "$WORK/makepkg/build" "$WORK/makepkg/src"
export PKGDEST="$REPO_DIR"
export BUILDDIR="$WORK/makepkg/build"
export SRCDEST="$WORK/makepkg/src"
export MAKEFLAGS="${MAKEFLAGS:--j$(nproc)}"

TMP="$(mktemp -d)"
trap 'rm -rf "$TMP"' EXIT

# --- Discover packages and their local dependencies -------------------------

HOST_ARCH="$(uname -m)"
declare -A LOCAL_DEPS=()
ALL=()
for dir in "$PKG_SRC"/*/; do
  name="$(basename "$dir")"
  [[ -f "$dir/PKGBUILD" ]] || continue
  (cd "$dir" && makepkg --printsrcinfo) >"$TMP/$name.srcinfo"
  if ! grep -qE "^[[:space:]]*arch = (any|${HOST_ARCH})$" "$TMP/$name.srcinfo"; then
    continue
  fi
  ALL+=("$name")
done

for name in "${ALL[@]}"; do
  deps=""
  while read -r dep; do
    dep="${dep%%[<>=]*}"
    for other in "${ALL[@]}"; do
      [[ "$other" != "$name" && "$dep" == "$other" ]] && deps+="$other "
    done
  done < <(sed -nE 's/^\s*(depends|makedepends|checkdepends) = (.*)$/\2/p' "$TMP/$name.srcinfo")
  LOCAL_DEPS[$name]="$deps"
done

# Topological sort so local dependencies are built first.
ORDER=()
declare -A STATE=()
visit() {
  local n="$1" d
  [[ "${STATE[$n]:-}" == "done" ]] && return 0
  [[ "${STATE[$n]:-}" == active ]] && die "dependency cycle involving $n"
  STATE[$n]=active
  for d in ${LOCAL_DEPS[$n]}; do visit "$d"; done
  STATE[$n]="done"
  ORDER+=("$n")
}

if (($#)); then
  for want in "$@"; do
    [[ -n "${LOCAL_DEPS[$want]+x}" ]] || die "unknown package: $want"
    visit "$want"
  done
else
  for name in "${ALL[@]}"; do visit "$name"; done
fi

# --- Build -------------------------------------------------------------------

install_local() {
  local name="$1" files
  mapfile -t files < <(cd "$PKG_SRC/$name" && makepkg --packagelist)
  log "installing local dependency $name"
  sudo pacman -U --needed --noconfirm --asdeps --nodeps "${files[@]}"
}

for name in "${ORDER[@]}"; do
  dir="$PKG_SRC/$name"
  mapfile -t outputs < <(cd "$dir" && makepkg --packagelist)

  # Up to date when every output exists and no file in the package directory
  # (following symlinks, e.g. defaults.yml -> config/) is newer than it.
  built=1
  for f in "${outputs[@]}"; do
    if [[ ! -f "$f" ]] || [[ -n "$(find -L "$dir" -newer "$f" -print -quit)" ]]; then
      built=0
    fi
  done

  if [[ $built -eq 1 && "${FORCE:-0}" != 1 ]]; then
    log "$name is up to date"
  elif grep -qE '^\s*makedepends = ' "$TMP/$name.srcinfo"; then
    log "building $name"
    for dep in ${LOCAL_DEPS[$name]}; do install_local "$dep"; done
    (cd "$dir" && makepkg --syncdeps --noconfirm --needed --cleanbuild --clean --force)
  else
    # Nothing to compile (data/meta package): runtime deps are not needed here.
    log "building $name"
    (cd "$dir" && makepkg --nodeps --noconfirm --cleanbuild --clean --force)
  fi

  repo-add --remove --quiet "$REPO_DB" "${outputs[@]}"
done

log "repo ready: $REPO_DIR ($(find "$REPO_DIR" -name '*.pkg.tar.zst' | wc -l) packages)"
