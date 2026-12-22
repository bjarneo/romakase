#!/usr/bin/env bash
#
# Write and sign the manifest of an update bundle. romakase-update installs a
# bundle only when a key in overlay-rootfs/usr/share/romakase/update-signers
# signed the manifest.
#
# Usage: ./scripts/sign-update.sh <bundle folder> [asset prefix]
#
#   ./scripts/sign-update.sh out/update
#   ./scripts/sign-update.sh out/h700/update h700-
#
# The prefix is the start of the file names in a GitHub release. One release
# holds the files of two targets, and the names must differ.
#
# Environment:
#   ROMAKASE_SIGNING_KEY  private key file
#                         (default: ~/.local/share/romakase/update-signing-key)
#   ROMAKASE_SIGNERS      public key file for the check after the signature
#
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
KEY="${ROMAKASE_SIGNING_KEY:-$HOME/.local/share/romakase/update-signing-key}"
SIGNERS="${ROMAKASE_SIGNERS:-$ROOT/overlay-rootfs/usr/share/romakase/update-signers}"

die() { printf 'sign-update: %s\n' "$*" >&2; exit 1; }

DIR="${1:-}"
PREFIX="${2:-}"
[[ -n "$DIR" ]] || { sed -n '3,19p' "$0" | sed 's/^# \{0,1\}//'; exit 1; }
[[ -f "$DIR/romakase-release" ]] || die "no romakase-release in $DIR"
[[ -f "$KEY" ]] || die "no signing key at $KEY"
[[ "$PREFIX" =~ ^[A-Za-z0-9._-]*$ ]] || die "wrong prefix: $PREFIX"

value() { sed -n "s/^$1=//p" "$DIR/romakase-release" | head -n1; }
target="$(value ROMAKASE_TARGET)"
version="$(value ROMAKASE_VERSION)"
date="$(value ROMAKASE_BUILD_DATE)"
case "$target" in
  x86_64) kernel=vmlinuz-linux ;;
  h700) kernel=Image ;;
  *) die "romakase-release has no known ROMAKASE_TARGET" ;;
esac
[[ -n "$version" && -n "$date" ]] || die "romakase-release has no version or build date"

manifest="$DIR/romakase-update-$target.manifest"
{
  echo "romakase-update 1"
  echo "target $target"
  echo "version $version"
  echo "date $date"
  [[ -z "$PREFIX" ]] || echo "prefix $PREFIX"
  for f in "$kernel" initramfs-romakase.img romakase.sfs romakase-release; do
    [[ -f "$DIR/$f" ]] || die "missing $DIR/$f"
    echo "file $f $(stat -c %s "$DIR/$f") $(sha256sum "$DIR/$f" | cut -d' ' -f1)"
  done
} >"$manifest"

rm -f "$manifest.sig"
ssh-keygen -q -Y sign -f "$KEY" -n romakase-update "$manifest"
ssh-keygen -Y verify -f "$SIGNERS" -I romakase-update -n romakase-update -s "$manifest.sig" <"$manifest" >/dev/null ||
  die "$SIGNERS does not contain the public key of $KEY"
echo "sign-update: signed $version for $target in $manifest"
