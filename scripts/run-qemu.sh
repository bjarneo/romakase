#!/usr/bin/env bash
#
# Boot out/romakase-x86_64.img in QEMU with UEFI (OVMF).
#
# Usage: ./scripts/run-qemu.sh [--headless] [--snapshot] [--grow SIZE] [image]
#
#   --headless   no window: VNC on 127.0.0.1:5900, serial console on stdio
#   --snapshot   discard all disk writes on exit (qemu -snapshot)
#   --grow SIZE  enlarge the image first (e.g. 16G) to exercise the
#                first-boot SHARE expansion
#
# Uses the host's qemu-system-x86_64 when installed (GUI with virgl, as in the
# README). Without it, QEMU runs headless inside an Arch container.
#
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
WORK="$ROOT/work"
IMG="$ROOT/out/romakase-x86_64.img"
HEADLESS=0 SNAPSHOT=0 GROW=""

while (($#)); do
  case "$1" in
    --headless) HEADLESS=1 ;;
    --snapshot) SNAPSHOT=1 ;;
    --grow) GROW="${2:?--grow needs a size}"; shift ;;
    -h | --help) sed -n '2,13p' "$0" | sed 's/^# \{0,1\}//'; exit 0 ;;
    -*) echo "unknown option: $1" >&2; exit 1 ;;
    *) IMG="$1" ;;
  esac
  shift
done

[[ -f "$IMG" ]] || { echo "image not found: $IMG (run the build first)" >&2; exit 1; }
[[ -z "$GROW" ]] || truncate -s "$GROW" "$IMG"
mkdir -p "$WORK"

OVMF_DIR=/usr/share/edk2/x64
# shellcheck disable=SC2054 # commas are QEMU option syntax
QEMU_ARGS=(
  -machine q35 -m 4G -smp 4
  -drive "if=pflash,format=raw,readonly=on,file=$OVMF_DIR/OVMF_CODE.4m.fd"
  -drive "if=pflash,format=raw,file=$WORK/OVMF_VARS.fd"
  -drive "format=raw,file=$IMG,if=virtio"
  -nic user,model=virtio-net-pci,hostfwd=tcp:127.0.0.1:2222-:22
  -device qemu-xhci -device usb-tablet
)
((SNAPSHOT)) && QEMU_ARGS+=(-snapshot)

if command -v qemu-system-x86_64 >/dev/null; then
  [[ -f "$WORK/OVMF_VARS.fd" ]] || cp "$OVMF_DIR/OVMF_VARS.4m.fd" "$WORK/OVMF_VARS.fd"
  if [[ -r /dev/kvm ]]; then QEMU_ARGS+=(-enable-kvm -cpu host); fi
  # shellcheck disable=SC2054
  if ((HEADLESS)); then
    QEMU_ARGS+=(-device virtio-vga -display none -vnc 127.0.0.1:0 -serial mon:stdio)
  else
    QEMU_ARGS+=(-device virtio-vga-gl -display gtk,gl=on
      -audiodev pipewire,id=snd0 -device ich9-intel-hda -device hda-output,audiodev=snd0)
  fi
  exec qemu-system-x86_64 "${QEMU_ARGS[@]}"
fi

ENGINE="${ENGINE:-$(command -v docker >/dev/null && echo docker || echo podman)}"
command -v "$ENGINE" >/dev/null || { echo "need qemu-system-x86_64 or docker/podman" >&2; exit 1; }
echo "qemu not installed on the host; running headless in a container."
echo "VNC: 127.0.0.1:5900   SSH: ssh -p 2222 romakase@127.0.0.1   quit: Ctrl-a x"

IMG_DIR="$(cd "$(dirname "$IMG")" && pwd)"
KVM=()
[[ -e /dev/kvm ]] && KVM=(--device /dev/kvm)
C_IMG="/img/$(basename "$IMG")" C_WORK=/work C_FWD=":2222"
QEMU_ARGS=("${QEMU_ARGS[@]//"$IMG"/"$C_IMG"}")
QEMU_ARGS=("${QEMU_ARGS[@]//"$WORK"/"$C_WORK"}")
QEMU_ARGS=("${QEMU_ARGS[@]//127.0.0.1:2222/"$C_FWD"}")
((${#KVM[@]})) && QEMU_ARGS+=(-enable-kvm -cpu host)
QEMU_ARGS+=(-device virtio-vga -display none -vnc 0.0.0.0:0 -serial mon:stdio)

exec "$ENGINE" run --rm -it "${KVM[@]}" \
  -p 127.0.0.1:5900:5900 -p 127.0.0.1:2222:2222 \
  -v "$IMG_DIR:/img" -v "$WORK:/work" \
  -v romakase-pacman-cache:/var/cache/pacman/pkg \
  docker.io/library/archlinux:latest bash -c '
    pacman -Sy --noconfirm --needed qemu-base qemu-hw-display-virtio-vga edk2-ovmf >/dev/null
    [ -f /work/OVMF_VARS.fd ] || cp /usr/share/edk2/x64/OVMF_VARS.4m.fd /work/OVMF_VARS.fd
    exec qemu-system-x86_64 "$@"' qemu "${QEMU_ARGS[@]}"
