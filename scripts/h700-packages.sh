#!/usr/bin/env bash
#
# The Arch Linux ARM packages of the H700 image.
#
# Arch Linux ARM has no package archive. config/h700/packages.lock names each
# package file and its SHA-256, so each build uses the same files.
#
# Usage:
#   ./scripts/h700-packages.sh fetch               download the files of the lock
#   ./scripts/h700-packages.sh list image|build    print the files of one set
#   ./scripts/h700-packages.sh update [YYYY/MM/DD] write a new lock on an x86-64 host
#
# "image" is the set in the handheld image. "build" is the set that compiles
# packages/ and assembles the image. "update" reads the package names from
# config/h700/packages.list and from the PKGBUILD files, checks each package
# with the key of Arch Linux ARM, and keeps the date of the lock by default.
#
# Environment:
#   ENGINE                  docker | podman (default: docker if available)
#   ROMAKASE_BUILDER_IMAGE  Arch Linux image that "update" uses
#
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
ENGINE="${ENGINE:-$(command -v docker >/dev/null && echo docker || echo podman)}"
IMAGE="${ROMAKASE_BUILDER_IMAGE:-docker.io/library/archlinux:base-devel}"
LOCK="${LOCK:-$ROOT/config/h700/packages.lock}"
export DEST="$ROOT/work/h700/packages"

ARCHIVE="https://pkgmirror.sametimetomorrow.net/aarch64/repos" # keeps about 3 months
MIRROR="https://arm-stable-mirror.omarchy.org/aarch64"
KEY="68B3537F39A313B3E574D06777193F152BDBE6A6" # Arch Linux ARM Build System

die() { printf '\033[1;31m==> h700-packages:\033[0m %s\n' "$*" >&2; exit 1; }
snapshot() { sed -n 's/^# Snapshot: //p' "$LOCK"; }

fetch_one() { # sha256, sets, repo/file
  local file="$DEST/${3##*/}" url
  for url in $SOURCES; do
    curl -fsSL --retry 3 --connect-timeout 15 -o "$file.part" "$url/$3" 2>/dev/null || continue
    if sha256sum --check --status <<<"$1  $file.part"; then
      mv "$file.part" "$file"
      return
    fi
    echo "wrong SHA-256 from $url: $3" >&2
  done
  rm -f "$file.part"
  echo "no source has $3" >&2
  return 1
}
export -f fetch_one

# Print the entries of the lock that have no correct file in $DEST.
missing() {
  local sum sets path
  while read -r sum sets path; do
    [[ -f "$DEST/${path##*/}" ]] && sha256sum --check --status <<<"$sum  $DEST/${path##*/}" && continue
    echo "$sum $sets $path"
  done < <(grep -v '^#' "$LOCK")
}

fetch() {
  mkdir -p "$DEST"
  local todo unknown
  unknown="$(sed 's/#.*//' "$ROOT/config/h700/packages.list" | tr -s ' \t' '\n' | sed '/^$/d; s|.*/||' |
    grep -vxFf <(ls "$ROOT/packages"; list image | sed -E 's/(-[^-]+){3}$//') || true)"
  [[ -z "$unknown" ]] || die "not in packages.lock: ${unknown//$'\n'/ }. Run ./scripts/h700-packages.sh update"
  todo="$(missing)"
  [[ -n "$todo" ]] || return 0
  echo "==> h700-packages: downloading $(wc -l <<<"$todo") files"
  SOURCES="$MIRROR $ARCHIVE/$(snapshot)"
  export SOURCES
  # shellcheck disable=SC2016 # expanded by the inner shell
  xargs -P 6 -L 1 bash -c 'fetch_one "$@"' _ <<<"$todo" ||
    die "some files are not available. Write a new lock: ./scripts/h700-packages.sh update YYYY/MM/DD"
}

list() {
  [[ "$1" == image || "$1" == build ]] || die "the set must be image or build"
  awk -v set="$1" '!/^#/ && index("," $2 ",", "," set ",") { sub(/.*\//, "", $3); print $3 }' "$LOCK"
}

update() {
  local date="${1:-$(snapshot)}"
  [[ "$date" =~ ^[0-9]{4}/[0-9]{2}/[0-9]{2}$ ]] || die "the date must be YYYY/MM/DD"
  mkdir -p "$DEST"
  # shellcheck disable=SC2016 # expanded inside the container
  "$ENGINE" run --rm -v "$ROOT:/src" -w /src \
    -e DATE="$date" -e ARCHIVE="$ARCHIVE" -e KEY="$KEY" -e OWNER="$(id -u):$(id -g)" \
    "$IMAGE" bash -euo pipefail -c '
      printf "%s\n" "[options]" "Architecture = aarch64" "DisableSandbox" "SigLevel = Never" >/tmp/pacman.conf
      for repo in core extra; do
        printf "%s\n" "[$repo]" "Server = $ARCHIVE/$DATE/$repo" >>/tmp/pacman.conf
      done
      mkdir /tmp/db /tmp/gnupg && chmod 0700 /tmp/gnupg
      arm() { pacman --config /tmp/pacman.conf --dbpath /tmp/db --noconfirm "$@"; }
      arm -Sy

      for file in packages/*/PKGBUILD; do
        pkgname="" depends=() makedepends=()
        source "$file"
        echo "$pkgname" >>/tmp/local
        printf "%s\n" "" "${depends[@]}" >>/tmp/depends
        printf "%s\n" "" "${makedepends[@]}" >>/tmp/makedepends
      done
      others() { sed "/^$/d" | grep -vxFf /tmp/local | sort -u; }
      sed "s/#.*//" config/h700/packages.list | tr -s " \t" "\n" | cat - /tmp/depends | others >/tmp/image
      printf "%s\n" base base-devel archlinuxarm-keyring git arch-install-scripts squashfs-tools dosfstools \
        e2fsprogs util-linux mtools zstd | cat - /tmp/depends /tmp/makedepends | others >/tmp/build
      for set in image build; do
        mapfile -t names </tmp/$set
        arm -Sp --print-format "%r/%f $set %h %g" "${names[@]}" | grep "^[a-z]*/" >>/tmp/files
      done

      {
        echo "# Arch Linux ARM packages of the H700 image: SHA-256, sets, file."
        echo "# scripts/h700-packages.sh writes this file. Do not edit it."
        echo "# Snapshot: $DATE"
        awk "{ sets[\$1] = sum[\$1] ? sets[\$1] \",\" \$2 : \$2; sum[\$1] = \$3 }
             END { for (f in sets) printf \"%s %-11s %s\n\", sum[f], sets[f], f }" /tmp/files | LC_ALL=C sort -k3
      } >/tmp/packages.lock
      trap "chown -R \"$OWNER\" work/h700/packages" EXIT
      LOCK=/tmp/packages.lock ./scripts/h700-packages.sh fetch

      # The hashes come from the archive. Check that Arch Linux ARM signed each file.
      tar -xJOf work/h700/packages/archlinuxarm-keyring-*.pkg.tar.xz usr/share/pacman/keyrings/archlinuxarm.gpg |
        gpg --homedir /tmp/gnupg --quiet --import
      while read -r path _ _ signature; do
        base64 -d <<<"$signature" >/tmp/signature
        gpg --homedir /tmp/gnupg --status-fd 1 --verify /tmp/signature "work/h700/packages/${path##*/}" 2>/dev/null |
          grep -q "^\[GNUPG:\] VALIDSIG .* $KEY\$" || { echo "wrong signature: $path" >&2; exit 1; }
      done </tmp/files
      echo "==> h700-packages: Arch Linux ARM signed all $(cut -d" " -f1 /tmp/files | sort -u | wc -l) files"

      cp /tmp/packages.lock config/h700/packages.lock
      chown "$OWNER" config/h700/packages.lock
    '
}

case "${1:-}" in
  fetch) fetch ;;
  list) list "${2:-}" ;;
  update) update "${2:-}" ;;
  *) sed -n '3,20s/^# \{0,1\}//p' "$0"; exit 1 ;;
esac
