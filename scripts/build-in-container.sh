#!/usr/bin/env bash
#
# Run the Romakase build pipeline inside a privileged Arch Linux container
# whose package database is pinned to the same Arch Linux Archive snapshot
# as config/pacman.conf. Useful on non-Arch hosts, without host sudo, and to
# guarantee packages/ are compiled against the exact libraries in the image.
#
# Usage: ./scripts/build-in-container.sh [repo] [rootfs] [image] [iso]
#
# Without a stage, the script runs repo, rootfs and image. The iso stage builds
# the installer from out/update, so it needs an earlier image stage.
#
# Environment:
#   ENGINE   docker | podman (default: docker if available)
#   FORCE=1  passed through to build-repo.sh
#   ROMAKASE_VERSION  passed through to build-rootfs.sh
#   SFS_LEVEL, IMG_LEVEL, NO_ZST  passed through to build-image.sh
#
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
ENGINE="${ENGINE:-$(command -v docker >/dev/null && echo docker || echo podman)}"
IMAGE="${ROMAKASE_BUILDER_IMAGE:-docker.io/library/archlinux:base-devel}"

STAGES=("$@")
((${#STAGES[@]})) || STAGES=(repo rootfs image)
for s in "${STAGES[@]}"; do
  case "$s" in repo | rootfs | image | iso) ;; *) echo "unknown stage: $s" >&2; exit 1 ;; esac
done

SNAPSHOT="$(sed -nE 's|^Server = https://archive.archlinux.org/repos/([0-9]{4}/[0-9]{2}/[0-9]{2})/.*|\1|p' "$ROOT/config/pacman.conf" | head -n1)"
[[ -n "$SNAPSHOT" ]] || { echo "could not read snapshot date from config/pacman.conf" >&2; exit 1; }

mkdir -p "$ROOT/out"

# shellcheck disable=SC2016 # expanded inside the container
exec "$ENGINE" run --rm --privileged \
  -v "$ROOT:/src" \
  -v "${ROMAKASE_WORK_VOL:-romakase-work}:/work" \
  -v romakase-pacman-cache:/var/cache/pacman/pkg \
  -e SNAPSHOT="$SNAPSHOT" \
  -e STAGES="${STAGES[*]}" \
  -e HOST_UID="$(id -u)" -e HOST_GID="$(id -g)" \
  -e FORCE="${FORCE:-0}" \
  -e ROMAKASE_VERSION="${ROMAKASE_VERSION:-}" \
  -e ROMAKASE_WORK=/work \
  -e SFS_LEVEL -e IMG_LEVEL -e NO_ZST \
  -w /src "$IMAGE" bash -euo pipefail -c '
    echo "==> container: pinning pacman to archive snapshot $SNAPSHOT"
    echo "Server = https://archive.archlinux.org/repos/$SNAPSHOT/\$repo/os/\$arch" >/etc/pacman.d/mirrorlist
    grep -q "^DisableSandbox" /etc/pacman.conf || sed -i "/^\[options\]/a DisableSandbox" /etc/pacman.conf
    pacman -Syy --noconfirm --needed archlinux-keyring >/dev/null
    pacman -Suu --noconfirm >/dev/null
    pacman -S --noconfirm --needed base-devel arch-install-scripts squashfs-tools \
      dosfstools e2fsprogs util-linux mtools zstd sudo git >/dev/null
    if [[ " $STAGES " == *" iso "* ]]; then
      pacman -S --noconfirm --needed mkinitcpio libisoburn efibootmgr libwebp xxhash >/dev/null
    fi

    id builder >/dev/null 2>&1 || useradd -m -u "$HOST_UID" -o builder
    echo "builder ALL=(ALL) NOPASSWD: ALL" >/etc/sudoers.d/builder
    mkdir -p /work/makepkg && chown -R builder /work/makepkg

    for stage in $STAGES; do
      case "$stage" in
        repo)   sudo -u builder --preserve-env=ROMAKASE_WORK,FORCE ./scripts/build-repo.sh ;;
        rootfs) ./scripts/build-rootfs.sh ;;
        image)  ./scripts/build-image.sh ;;
        iso)    ./scripts/build-iso.sh ;;
      esac
    done
    chown -R "$HOST_UID:$HOST_GID" /src/out
  '
