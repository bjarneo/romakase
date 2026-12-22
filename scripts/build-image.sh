#!/usr/bin/env bash
#
# Assemble the Romakase disk image from $ROMAKASE_WORK/rootfs:
#
#   out/romakase.sfs              read-only root (SquashFS, zstd)
#   out/romakase-x86_64.img       raw GPT disk image (for QEMU / dd)
#   out/romakase-x86_64.img.zst   compressed image to flash
#   out/update/                   update bundle for romakase-update
#
# Partition 1  ROMAKASE  1536 MiB  FAT32 ESP  systemd-boot + paired boot artifacts
# Partition 2  SHARE      256 MiB  ext4       /userdata (grown on first boot)
#
# No loop devices or mounts are needed: the ESP is filled with mtools and
# SHARE is populated with mkfs.ext4 -d, then both are written into the image.
#
# Usage: sudo ./scripts/build-image.sh
#
# Environment:
#   ROMAKASE_WORK   scratch directory (default: <repo>/work)
#   SFS_LEVEL       zstd level for the SquashFS (default: 19)
#   IMG_LEVEL       zstd level for the .img.zst (default: 19)
#   NO_ZST=1        skip compressing the disk image
#
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
WORK="${ROMAKASE_WORK:-$ROOT/work}"
ROOTFS="$WORK/rootfs"
OUT="$ROOT/out"
IMG="$OUT/romakase-x86_64.img"
SFS="$OUT/romakase.sfs"

ESP_MIB=1536
SHARE_MIB=256
ESP_START_MIB=1
SHARE_START_MIB=$((ESP_START_MIB + ESP_MIB))
IMG_MIB=$((SHARE_START_MIB + SHARE_MIB + 1)) # +1 MiB for the backup GPT

log() { printf '\033[1;35m==> build-image:\033[0m %s\n' "$*"; }
die() { printf '\033[1;31m==> build-image:\033[0m %s\n' "$*" >&2; exit 1; }

[[ $EUID -eq 0 ]] || die "must run as root (reads the root-owned rootfs)"
for cmd in mksquashfs mkfs.fat mkfs.ext4 mcopy mmd sfdisk zstd sha256sum; do
  command -v "$cmd" >/dev/null || die "$cmd not found"
done
[[ -d "$ROOTFS/usr" ]] || die "no rootfs at $ROOTFS; run ./scripts/build-rootfs.sh first"
for f in vmlinuz-linux initramfs-romakase.img; do
  [[ -f "$ROOTFS/boot/$f" ]] || die "missing $ROOTFS/boot/$f"
done
SDBOOT="$ROOTFS/usr/lib/systemd/boot/efi/systemd-bootx64.efi"
[[ -f "$SDBOOT" ]] || die "systemd-boot EFI binary not found in rootfs"

STAGE="$(mktemp -d "$WORK/image.XXXXXX")"
cleanup() { rm -rf "$STAGE" "$IMG.part"; }
trap cleanup EXIT

# Reproducible timestamps: the newest file in the rootfs, unless overridden.
: "${SOURCE_DATE_EPOCH:=$(stat -c %Y "$ROOTFS/etc/romakase-release")}"
export SOURCE_DATE_EPOCH
export MTOOLS_SKIP_CHECK=1

# --- SquashFS root -------------------------------------------------------------

log "mksquashfs (zstd level ${SFS_LEVEL:-19})"
mkdir -p "$OUT"
rm -f "$SFS"
mksquashfs "$ROOTFS" "$SFS" -noappend -quiet -no-progress -no-exports \
  -comp zstd -Xcompression-level "${SFS_LEVEL:-19}" -b 1M \
  -wildcards -e 'boot/*' 'var/cache/pacman/pkg/*' 'var/lib/pacman/sync/*' 'tmp/*' 'run/*'

sfs_bytes=$(stat -c %s "$SFS")
boot_bytes=$((sfs_bytes + $(stat -c %s "$ROOTFS/boot/vmlinuz-linux") + $(stat -c %s "$ROOTFS/boot/initramfs-romakase.img")))
((sfs_bytes < 4 * 1024 * 1024 * 1024 - 1)) || die "romakase.sfs exceeds FAT32's 4 GiB file limit"
# Current + .prev sets must both fit on ROMAKASE for romakase-update.
if ((2 * boot_bytes > (ESP_MIB - 64) * 1024 * 1024)); then
  log "warning: boot set is $((boot_bytes / 1048576)) MiB; ROMAKASE cannot hold it twice for updates"
fi
log "romakase.sfs: $((sfs_bytes / 1048576)) MiB"

# --- Update bundle (also the source of truth for the ESP) ------------------------

log "update bundle"
rm -rf "$OUT/update"
mkdir -p "$OUT/update"
cp "$ROOTFS/boot/vmlinuz-linux" "$ROOTFS/boot/initramfs-romakase.img" "$OUT/update/"
ln "$SFS" "$OUT/update/romakase.sfs" 2>/dev/null || cp "$SFS" "$OUT/update/romakase.sfs"
cp "$ROOTFS/etc/romakase-release" "$OUT/update/romakase-release"
(cd "$OUT/update" && sha256sum vmlinuz-linux initramfs-romakase.img romakase.sfs >SHA256SUMS)

# --- ROMAKASE (ESP) ---------------------------------------------------------------

log "ROMAKASE: FAT32 ${ESP_MIB} MiB"
ESP="$STAGE/esp.img"
mkfs.fat -F 32 -n ROMAKASE -i "$(printf '%08X' $((SOURCE_DATE_EPOCH & 0xFFFFFFFF)))" \
  -C "$ESP" $((ESP_MIB * 1024)) >/dev/null

mkdir -p "$STAGE/esp/EFI/BOOT" "$STAGE/esp/EFI/systemd" "$STAGE/esp/loader/entries"
cp "$SDBOOT" "$STAGE/esp/EFI/BOOT/BOOTX64.EFI"
cp "$SDBOOT" "$STAGE/esp/EFI/systemd/systemd-bootx64.efi"

cat >"$STAGE/esp/loader/loader.conf" <<'EOF'
default romakase.conf
timeout 0
console-mode keep
EOF

OPTIONS="quiet loglevel=3 rd.udev.log_level=3 systemd.show_status=auto systemd.gpt_auto=0 nowatchdog"
cat >"$STAGE/esp/loader/entries/romakase.conf" <<EOF
title   Romakase
sort-key 10
linux   /vmlinuz-linux
initrd  /initramfs-romakase.img
options $OPTIONS
EOF
# Until the first update there is no .prev set: Recovery boots the current
# set without the saved overlay (the initramfs falls back to romakase.sfs).
# romakase-update rewrites this entry to point at the .prev artifacts.
cat >"$STAGE/esp/loader/entries/romakase-recovery.conf" <<EOF
title   Romakase (Recovery)
sort-key 20
linux   /vmlinuz-linux
initrd  /initramfs-romakase.img
options $OPTIONS romakase.prev=1 romakase.nooverlay=1
EOF

cp "$OUT/update/vmlinuz-linux" "$OUT/update/initramfs-romakase.img" \
  "$OUT/update/romakase-release" "$STAGE/esp/"

# mcopy: directories recursively, then the big image on its own.
mcopy -i "$ESP" -s -p -m "$STAGE/esp/EFI" "$STAGE/esp/loader" ::/
mcopy -i "$ESP" -p -m "$STAGE/esp/vmlinuz-linux" "$STAGE/esp/initramfs-romakase.img" \
  "$STAGE/esp/romakase-release" ::/
mcopy -i "$ESP" -p -m "$SFS" ::/romakase.sfs

# --- SHARE (ext4) ------------------------------------------------------------------

log "SHARE: ext4 ${SHARE_MIB} MiB"
uid="$(awk -F: '$1 == "romakase" { print $3 ":" $4 }' "$ROOTFS/etc/passwd")"
[[ -n "$uid" ]] || die "user romakase missing from rootfs"
SKEL="$STAGE/share"
install -d -o "${uid%:*}" -g "${uid#*:}" "$SKEL" \
  "$SKEL"/{roms,bios,saves,states,screenshots,media,system} \
  "$SKEL"/system/core-options
# Bind-mount sources for /etc and user SSH state must exist before fstab mounts run.
install -d -m 0700 -o 0 -g 0 "$SKEL"/system/{nm-connections,bluetooth,ssh}
install -d -m 0700 -o "${uid%:*}" -g "${uid#*:}" "$SKEL"/system/ssh-user

mkfs.ext4 -q -F -L SHARE -m 0 -T default -E "root_owner=${uid}" \
  -U "$(printf '%08x-0000-4000-8000-000000000002' $((SOURCE_DATE_EPOCH & 0xFFFFFFFF)))" \
  -d "$SKEL" "$STAGE/share.img" "${SHARE_MIB}M"

# --- Disk image ---------------------------------------------------------------------

log "assembling $(basename "$IMG") (${IMG_MIB} MiB)"
rm -f "$IMG" "$IMG.part"
truncate -s "${IMG_MIB}M" "$IMG.part"
sfdisk --quiet "$IMG.part" <<EOF
label: gpt
first-lba: 2048
start=$((ESP_START_MIB * 2048)), size=$((ESP_MIB * 2048)), type=uefi, name="ROMAKASE"
start=$((SHARE_START_MIB * 2048)), size=$((SHARE_MIB * 2048)), type=linux, name="SHARE"
EOF
dd if="$ESP" of="$IMG.part" bs=1M seek="$ESP_START_MIB" conv=notrunc,sparse status=none
dd if="$STAGE/share.img" of="$IMG.part" bs=1M seek="$SHARE_START_MIB" conv=notrunc,sparse status=none
mv "$IMG.part" "$IMG"

if [[ "${NO_ZST:-0}" != 1 ]]; then
  log "compressing (zstd level ${IMG_LEVEL:-19})"
  zstd -q -f -T0 "-${IMG_LEVEL:-19}" "$IMG" -o "$IMG.zst"
  (cd "$OUT" && sha256sum "$(basename "$IMG.zst")" >"$(basename "$IMG.zst").sha256")
fi

chmod 0644 "$OUT"/update/* "$SFS" "$IMG"* 2>/dev/null || true
log "done:"
du -h --apparent-size "$IMG"* "$SFS" | sed 's/^/    /'
